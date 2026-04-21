#!/bin/bash

# 加载环境变量
if [ -f .env ]; then
    export $(grep -v '^#' .env | xargs)
fi

# JMeter路径配置
JMETER_HOME=${JMETER_HOME:-""}
JMETER_CMD="jmeter"

# 测试计划选项
TEST_PLAN_DEFAULT="jmeter-redis-test.jmx"
TEST_PLAN_JSR223="jmeter-redis-test-jsr223.jmx"

# 检查JMeter是否安装
check_jmeter() {
    if command -v jmeter &> /dev/null; then
        echo "JMeter is installed: $(jmeter --version 2>&1 | head -n 1)"
        return 0
    elif [ -n "$JMETER_HOME" ] && [ -x "$JMETER_HOME/bin/jmeter" ]; then
        JMETER_CMD="$JMETER_HOME/bin/jmeter"
        echo "JMeter found at: $JMETER_HOME"
        return 0
    else
        echo "Error: JMeter is not installed or JMETER_HOME is not set."
        echo "Please install JMeter from: https://jmeter.apache.org/download_jmeter.cgi"
        return 1
    fi
}

# 下载Jedis库及其依赖
download_jedis_libraries() {
    JEDIS_VERSION="4.4.4"
    COMMONS_POOL2_VERSION="2.12.0"
    GSON_VERSION="2.10.1"
    
    JEDIS_JAR="jedis-$JEDIS_VERSION.jar"
    COMMONS_POOL2_JAR="commons-pool2-$COMMONS_POOL2_VERSION.jar"
    GSON_JAR="gson-$GSON_VERSION.jar"
    
    LIB_DIR="./lib"
    
    # 创建lib目录
    mkdir -p "$LIB_DIR"
    
    echo "Checking and downloading required libraries..."
    
    # 检查并下载Jedis
    if [ ! -f "$LIB_DIR/$JEDIS_JAR" ]; then
        echo "Downloading Jedis $JEDIS_VERSION..."
        curl -L -o "$LIB_DIR/$JEDIS_JAR" \
            "https://repo1.maven.org/maven2/redis/clients/jedis/$JEDIS_VERSION/jedis-$JEDIS_VERSION.jar" 2>/dev/null
        if [ $? -eq 0 ] && [ -f "$LIB_DIR/$JEDIS_JAR" ]; then
            echo "Jedis downloaded successfully: $LIB_DIR/$JEDIS_JAR"
        else
            echo "Warning: Failed to download Jedis."
        fi
    else
        echo "Jedis already exists: $LIB_DIR/$JEDIS_JAR"
    fi
    
    # 检查并下载Apache Commons Pool2
    if [ ! -f "$LIB_DIR/$COMMONS_POOL2_JAR" ]; then
        echo "Downloading Apache Commons Pool2 $COMMONS_POOL2_VERSION..."
        curl -L -o "$LIB_DIR/$COMMONS_POOL2_JAR" \
            "https://repo1.maven.org/maven2/org/apache/commons/commons-pool2/$COMMONS_POOL2_VERSION/commons-pool2-$COMMONS_POOL2_VERSION.jar" 2>/dev/null
        if [ $? -eq 0 ] && [ -f "$LIB_DIR/$COMMONS_POOL2_JAR" ]; then
            echo "Apache Commons Pool2 downloaded successfully: $LIB_DIR/$COMMONS_POOL2_JAR"
        else
            echo "Warning: Failed to download Apache Commons Pool2."
        fi
    else
        echo "Apache Commons Pool2 already exists: $LIB_DIR/$COMMONS_POOL2_JAR"
    fi
    
    # 检查并下载Gson
    if [ ! -f "$LIB_DIR/$GSON_JAR" ]; then
        echo "Downloading Gson $GSON_VERSION..."
        curl -L -o "$LIB_DIR/$GSON_JAR" \
            "https://repo1.maven.org/maven2/com/google/code/gson/gson/$GSON_VERSION/gson-$GSON_VERSION.jar" 2>/dev/null
        if [ $? -eq 0 ] && [ -f "$LIB_DIR/$GSON_JAR" ]; then
            echo "Gson downloaded successfully: $LIB_DIR/$GSON_JAR"
        else
            echo "Warning: Failed to download Gson."
        fi
    else
        echo "Gson already exists: $LIB_DIR/$GSON_JAR"
    fi
    
    # 检查所有必需的库是否存在
    if [ -f "$LIB_DIR/$JEDIS_JAR" ] && [ -f "$LIB_DIR/$COMMONS_POOL2_JAR" ] && [ -f "$LIB_DIR/$GSON_JAR" ]; then
        echo ""
        echo "All required libraries are available!"
        return 0
    else
        echo ""
        echo "Warning: Some libraries may be missing."
        echo "Please download them manually and place them in the $LIB_DIR directory."
        echo ""
        echo "Required libraries:"
        echo "  1. Jedis $JEDIS_VERSION: https://mvnrepository.com/artifact/redis.clients/jedis"
        echo "  2. Apache Commons Pool2 $COMMONS_POOL2_VERSION: https://mvnrepository.com/artifact/org.apache.commons/commons-pool2"
        echo "  3. Gson $GSON_VERSION: https://mvnrepository.com/artifact/com.google.code.gson/gson"
        return 1
    fi
}

# 选择测试计划
select_test_plan() {
    echo ""
    echo "Available test plans:"
    echo "  1. jmeter-redis-test.jmx (Uses built-in InfluxDB Backend Listener - may have compatibility issues with JMeter 5.5)"
    echo "  2. jmeter-redis-test-jsr223.jmx (Uses JSR223 PostProcessor for InfluxDB - more compatible)"
    echo ""
    
    read -p "Please select a test plan (1 or 2, default: 2): " selection
    
    case $selection in
        1)
            SELECTED_TEST_PLAN="$TEST_PLAN_DEFAULT"
            ;;
        2|*)
            SELECTED_TEST_PLAN="$TEST_PLAN_JSR223"
            ;;
    esac
    
    echo "Selected test plan: $SELECTED_TEST_PLAN"
}

# 运行JMeter测试
run_jmeter_test() {
    TEST_PLAN="./$SELECTED_TEST_PLAN"
    PROPERTIES_FILE="./user.properties"
    RESULTS_DIR="./results"
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    
    # 检查测试计划文件是否存在
    if [ ! -f "$TEST_PLAN" ]; then
        echo "Error: Test plan file not found: $TEST_PLAN"
        return 1
    fi
    
    # 创建结果目录
    mkdir -p "$RESULTS_DIR"
    
    # 构建类路径
    CLASSPATH=""
    if [ -d "./lib" ]; then
        for jar in ./lib/*.jar; do
            if [ -f "$jar" ]; then
                if [ -z "$CLASSPATH" ]; then
                    CLASSPATH="$jar"
                else
                    CLASSPATH="$CLASSPATH:$jar"
                fi
            fi
        done
    fi
    
    # 构建JMeter命令
    JMETER_ARGS=""
    
    # 添加类路径
    if [ -n "$CLASSPATH" ]; then
        # 设置JMeter的user.classpath属性
        export JVM_ARGS="-Duser.classpath=$CLASSPATH"
        echo "Using classpath: $CLASSPATH"
    fi
    
    # 添加属性文件
    if [ -f "$PROPERTIES_FILE" ]; then
        JMETER_ARGS="$JMETER_ARGS -p $PROPERTIES_FILE"
    fi
    
    # 添加测试计划
    JMETER_ARGS="$JMETER_ARGS -n -t $TEST_PLAN"
    
    # 添加结果文件
    JMETER_ARGS="$JMETER_ARGS -l $RESULTS_DIR/results_${TIMESTAMP}.jtl"
    
    # 添加日志文件
    JMETER_ARGS="$JMETER_ARGS -j $RESULTS_DIR/jmeter_${TIMESTAMP}.log"
    
    # 添加JVM参数
    export JVM_ARGS="$JVM_ARGS -Xms1g -Xmx2g -XX:MaxMetaspaceSize=256m"
    
    echo ""
    echo "Starting JMeter test with the following parameters:"
    echo "  - Test Plan: $SELECTED_TEST_PLAN"
    echo "  - Threads: ${THREADS:-10}"
    echo "  - Loops: ${LOOPS:-100}"
    echo "  - Duration: ${DURATION:-300} seconds"
    echo "  - Redis Host: ${REDIS_HOST:-localhost}"
    echo "  - Redis Port: ${REDIS_PORT:-6379}"
    echo ""
    echo "Test results will be saved to: $RESULTS_DIR"
    echo ""
    echo "Starting test in 3 seconds..."
    sleep 3
    
    # 运行JMeter
    echo "Running JMeter test..."
    echo "Command: $JMETER_CMD $JMETER_ARGS"
    echo ""
    
    $JMETER_CMD $JMETER_ARGS
    
    # 检查测试结果
    if [ $? -eq 0 ]; then
        echo ""
        echo "JMeter test completed successfully!"
        echo "Results saved to: $RESULTS_DIR/results_${TIMESTAMP}.jtl"
        echo "Logs saved to: $RESULTS_DIR/jmeter_${TIMESTAMP}.log"
        echo ""
        echo "Viewing results in Grafana:"
        echo "  1. Open Grafana: http://localhost:3000"
        echo "  2. Login with: admin / admin123"
        echo "  3. Navigate to 'JMeter Redis Performance Dashboard'"
        echo "  4. You should see real-time metrics being displayed"
    else
        echo "Error: JMeter test failed with exit code $?"
        echo "Check the log file for more details: $RESULTS_DIR/jmeter_${TIMESTAMP}.log"
        echo ""
        echo "Troubleshooting tips:"
        echo "  1. Make sure Redis is running: ./start.sh"
        echo "  2. Make sure Jedis library is in ./lib directory"
        echo "  3. Check JMeter logs for more details"
    fi
}

# 显示使用说明
show_usage() {
    echo ""
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -h, --help      Show this help message"
    echo "  -1              Use test plan 1 (jmeter-redis-test.jmx)"
    echo "  -2              Use test plan 2 (jmeter-redis-test-jsr223.jmx) - default"
    echo ""
    echo "Examples:"
    echo "  $0              Run with interactive selection"
    echo "  $0 -2           Run with test plan 2 (JSR223 version)"
    echo ""
}

# 主函数
main() {
    echo "======================================="
    echo "  JMeter Redis Performance Test Runner"
    echo "======================================="
    echo ""
    
    # 解析命令行参数
    while getopts ":h12" opt; do
        case $opt in
            h)
                show_usage
                exit 0
                ;;
            1)
                SELECTED_TEST_PLAN="$TEST_PLAN_DEFAULT"
                ;;
            2)
                SELECTED_TEST_PLAN="$TEST_PLAN_JSR223"
                ;;
            \?)
                echo "Invalid option: -$OPTARG" >&2
                show_usage
                exit 1
                ;;
        esac
    done
    
    # 检查JMeter
    if ! check_jmeter; then
        exit 1
    fi
    
    # 下载Jedis库
    download_jedis_libraries
    
    # 如果没有通过命令行参数选择测试计划，则交互式选择
    if [ -z "$SELECTED_TEST_PLAN" ]; then
        select_test_plan
    else
        echo "Selected test plan: $SELECTED_TEST_PLAN"
    fi
    
    # 运行测试
    run_jmeter_test
}

# 执行主函数
main "$@"
