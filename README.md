# Immersive_output_experience

## JMeter Redis Performance Testing with InfluxDB and Grafana

这是一个完整的性能测试解决方案，用于使用JMeter测试Redis性能，将测试结果存储到InfluxDB，并通过Grafana进行实时可视化展示。

## ⚠️ 重要更新：兼容性问题修复

**问题描述**：
如果您遇到以下错误：
```
Error in NonGUIDriver java.lang.IllegalArgumentException: Problem loading XML from:'...'. 
Cause: MissingFieldException: Field not found in class.
```

**原因分析**：
这是由于JMeter版本不兼容导致的：
1. 原始测试计划文件指定了JMeter 5.6.3版本，但您的系统安装的是JMeter 5.5
2. `influxdbToken`参数是JMeter 5.6+才支持的功能
3. 原始方案使用了JDBC方式连接Redis，需要特殊的Redis JDBC驱动

**解决方案**：
我们提供了两个测试计划文件：
1. **`jmeter-redis-test.jmx`** - 原始版本，使用内置InfluxDB监听器和JDBC连接（可能有兼容性问题）
2. **`jmeter-redis-test-jsr223.jmx`** - 推荐版本，使用JSR223 Sampler和PostProcessor（更兼容）

### 推荐方案的优势

1. **兼容性更好**：使用JSR223 Groovy脚本，兼容JMeter 5.5及以上版本
2. **更可靠的Redis连接**：使用Jedis Java客户端库，这是Redis官方推荐的Java客户端
3. **更灵活的InfluxDB集成**：使用自定义的HTTP PostProcessor发送数据，兼容InfluxDB 2.x API
4. **更容易调试**：所有逻辑都在Groovy脚本中，可以方便地修改和调试

## 架构概览

- **Redis**: 被测试的目标服务
- **JMeter**: 性能测试工具，用于模拟并发用户和执行Redis操作
- **InfluxDB**: 时间序列数据库，用于存储JMeter测试结果
- **Grafana**: 可视化工具，用于实时展示性能测试指标

## 目录结构

```
.
├── docker-compose.yml              # Docker Compose配置文件，定义Redis、InfluxDB和Grafana服务
├── jmeter-redis-test.jmx           # 原始测试计划（可能有兼容性问题）
├── jmeter-redis-test-jsr223.jmx    # 推荐测试计划（更兼容）
├── user.properties                  # JMeter配置文件
├── .env                             # 环境变量配置文件
├── start.sh                         # 启动所有服务的脚本
├── stop.sh                          # 停止所有服务的脚本
├── run-test.sh                      # 运行JMeter测试的脚本
├── grafana-datasources/             # Grafana数据源配置
│   └── datasources.yml
├── grafana-dashboards/              # Grafana仪表盘配置
│   ├── dashboard-provider.yml
│   └── jmeter-redis-dashboard.json
├── lib/                             # 依赖库目录（运行时创建）
├── results/                         # 测试结果目录（运行时创建）
└── README.md                        # 本文档
```

## 前置要求

1. **Docker 和 Docker Compose**: 用于运行Redis、InfluxDB和Grafana服务
2. **JMeter 5.5+**: 用于执行性能测试
   - 下载地址: https://jmeter.apache.org/download_jmeter.cgi
   - 安装后设置`JMETER_HOME`环境变量
3. **Java 8+**: JMeter运行需要

## 快速开始

### 步骤1：启动Docker服务

```bash
# 给脚本添加执行权限（如果还没有）
chmod +x start.sh stop.sh run-test.sh

# 启动Redis、InfluxDB和Grafana
./start.sh
```

这将启动以下服务：
- **Redis**: `localhost:6379`
- **InfluxDB**: `http://localhost:8086`
  - 用户名: `admin`
  - 密码: `admin12345`
  - 组织: `jmeter-org`
  - 存储桶: `jmeter-metrics`
  - 令牌: `jmeter-token-12345`
- **Grafana**: `http://localhost:3000`
  - 用户名: `admin`
  - 密码: `admin123`

### 步骤2：准备JMeter和依赖库

```bash
# 检查JMeter是否安装
jmeter --version

# 或者设置JMETER_HOME环境变量
export JMETER_HOME=/path/to/jmeter
```

### 步骤3：运行性能测试

```bash
# 运行JMeter测试（推荐使用默认选项）
./run-test.sh
```

脚本会自动：
1. 检查JMeter安装
2. 下载所需的依赖库（Jedis、Apache Commons Pool2、Gson）
3. 提供测试计划选择（推荐选择选项2）
4. 运行测试并保存结果

#### 命令行选项

```bash
# 显示帮助信息
./run-test.sh -h

# 直接使用测试计划2（JSR223版本，推荐）
./run-test.sh -2

# 直接使用测试计划1（原始版本，可能有兼容性问题）
./run-test.sh -1
```

### 步骤4：查看测试结果

1. 打开浏览器访问Grafana: `http://localhost:3000`
2. 使用默认凭证登录（admin/admin123）
3. 导航到 "JMeter Redis Performance Dashboard"
4. 查看实时性能指标

仪表盘显示的指标包括：
- **Total Requests**: 总请求数
- **Total Errors**: 总错误数
- **Throughput**: 每秒请求数
- **Response Times**: 响应时间（平均值、90%、95%、99%）
- **Active Threads**: 活跃线程数

## 配置说明

### 修改测试参数

编辑`.env`文件来修改测试参数：

```env
# Redis Configuration
REDIS_HOST=localhost
REDIS_PORT=6379

# InfluxDB Configuration
INFLUXDB_URL=http://localhost:8086
INFLUXDB_TOKEN=jmeter-token-12345
INFLUXDB_ORG=jmeter-org
INFLUXDB_BUCKET=jmeter-metrics

# JMeter Test Configuration
JMETER_THREADS=10      # 并发线程数
JMETER_LOOPS=100        # 每个线程的循环次数
JMETER_DURATION=300     # 测试持续时间（秒）
```

### 修改JMeter测试计划

#### 使用JMeter GUI修改

```bash
# 打开JMeter GUI并加载测试计划
jmeter -t jmeter-redis-test-jsr223.jmx
```

在GUI中可以：
- 查看测试结构
- 修改参数
- 调试测试
- 添加新的采样器和监听器

#### 当前测试计划包含的Redis操作

1. **SET Operation**: 设置键值对
2. **GET Operation**: 获取值
3. **INCR Operation**: 递增计数器
4. **LPUSH Operation**: 向列表添加元素
5. **LRANGE Operation**: 从列表获取元素

### 自定义Redis操作

如果需要添加更多Redis操作，可以修改`jmeter-redis-test-jsr223.jmx`文件中的JSR223 Sampler。例如，添加Hash操作：

```groovy
import redis.clients.jedis.Jedis;
import redis.clients.jedis.JedisPool;

String poolKey = "jedisPool_" + ctx.getThreadNum();
JedisPool jedisPool = vars.getObject(poolKey);

try (Jedis jedis = jedisPool.getResource()) {
    String key = "test:hash:" + ctx.getThreadNum();
    
    SampleResult.sampleStart();
    // 设置Hash字段
    jedis.hset(key, "field1", "value1");
    jedis.hset(key, "field2", "value2");
    
    // 获取Hash所有字段
    Map<String, String> result = jedis.hgetAll(key);
    SampleResult.sampleEnd();
    
    SampleResult.setSuccessful(result != null);
    SampleResult.setResponseCode("200");
    SampleResult.setResponseData("HGETALL " + key + " = " + result.toString(), "UTF-8");
} catch (Exception e) {
    SampleResult.setSuccessful(false);
    log.error("Redis HSET/HGETALL operation failed", e);
}
```

## 故障排除指南

### 问题1：测试计划加载失败（Field not found in class）

**错误信息**：
```
Error in NonGUIDriver java.lang.IllegalArgumentException: Problem loading XML from:'...'. 
Cause: MissingFieldException: Field not found in class.
```

**原因**：
- JMeter版本不匹配
- 测试计划使用了当前JMeter版本不支持的功能

**解决方案**：
1. 使用推荐的测试计划：
   ```bash
   ./run-test.sh -2
   ```

2. 或者手动修改测试计划，移除不兼容的参数：
   - 移除`influxdbToken`参数（JMeter 5.5不支持）
   - 使用JSR223方式替代内置监听器

### 问题2：Redis连接失败

**错误信息**：
```
Redis connection pool not initialized
或
Failed to connect to Redis
```

**原因**：
- Redis服务未启动
- Redis连接参数错误
- 网络问题

**解决方案**：
1. 检查Redis服务状态：
   ```bash
   docker-compose ps
   ```

2. 如果Redis未运行，启动服务：
   ```bash
   ./start.sh
   ```

3. 检查Redis连接参数：
   - 确保`.env`文件中的`REDIS_HOST`和`REDIS_PORT`正确
   - 默认值：`REDIS_HOST=localhost`, `REDIS_PORT=6379`

4. 测试Redis连接：
   ```bash
   redis-cli ping
   # 应该返回 PONG
   ```

### 问题3：Jedis库缺失

**错误信息**：
```
ClassNotFoundException: redis.clients.jedis.Jedis
或
NoClassDefFoundError: redis/clients/jedis/JedisPool
```

**原因**：
- Jedis库未下载或未正确放置
- 类路径配置问题

**解决方案**：
1. 运行脚本会自动下载依赖库：
   ```bash
   ./run-test.sh
   ```

2. 如果自动下载失败，手动下载：
   - Jedis: https://mvnrepository.com/artifact/redis.clients/jedis
   - Apache Commons Pool2: https://mvnrepository.com/artifact/org.apache.commons/commons-pool2
   - Gson: https://mvnrepository.com/artifact/com.google.code.gson/gson

3. 将下载的JAR文件放入`./lib`目录

4. 验证库文件：
   ```bash
   ls -la ./lib/
   # 应该看到类似这样的文件：
   # jedis-4.4.4.jar
   # commons-pool2-2.12.0.jar
   # gson-2.10.1.jar
   ```

### 问题4：InfluxDB数据发送失败

**错误信息**：
```
Failed to send metrics to InfluxDB
或
InfluxDB write returned code: 4xx/5xx
```

**原因**：
- InfluxDB服务未启动
- InfluxDB连接参数错误
- 认证令牌无效
- 网络问题

**解决方案**：
1. 检查InfluxDB服务状态：
   ```bash
   docker-compose ps
   ```

2. 检查InfluxDB连接：
   ```bash
   curl http://localhost:8086/health
   # 应该返回类似 {"status":"pass"} 的响应
   ```

3. 验证InfluxDB参数：
   - 检查`.env`文件中的InfluxDB配置
   - 默认值：
     - `INFLUXDB_URL=http://localhost:8086`
     - `INFLUXDB_TOKEN=jmeter-token-12345`
     - `INFLUXDB_ORG=jmeter-org`
     - `INFLUXDB_BUCKET=jmeter-metrics`

4. 检查Grafana是否能看到数据：
   - 打开Grafana: `http://localhost:3000`
   - 导航到 "JMeter Redis Performance Dashboard"
   - 检查时间范围选择是否正确

### 问题5：Grafana仪表盘没有数据

**可能的原因**：
1. 测试还没有开始运行
2. InfluxDB数据源配置错误
3. 时间范围选择不正确
4. 数据写入失败

**解决方案**：
1. 确保测试正在运行：
   - 检查JMeter进程是否在运行
   - 查看JMeter日志文件

2. 检查Grafana数据源配置：
   - 登录Grafana
   - 导航到 Configuration > Data Sources
   - 确认InfluxDB数据源配置正确
   - 点击 "Save & test" 验证连接

3. 检查时间范围：
   - 在Grafana仪表盘右上角
   - 确保时间范围包含测试运行的时间段
   - 可以选择 "Last 5 minutes" 或 "Last 30 minutes"

4. 检查InfluxDB中的数据：
   ```bash
   # 使用InfluxDB CLI查询数据
   docker exec -it influxdb-server influx query 'from(bucket:"jmeter-metrics") |> range(start: -1h)'
   ```

### 问题6：JMeter GUI无法打开测试计划

**可能的原因**：
1. JMeter版本不兼容
2. 测试计划文件损坏
3. 缺少必要的插件

**解决方案**：
1. 使用命令行模式运行测试（推荐）：
   ```bash
   ./run-test.sh -2
   ```

2. 检查JMeter版本：
   ```bash
   jmeter --version
   ```

3. 如果需要使用GUI，尝试以下步骤：
   - 确保使用的是JMeter 5.5或以上版本
   - 检查是否有必要的插件
   - 尝试重新创建测试计划

## 性能最佳实践

### 1. 使用非GUI模式

始终在实际测试时使用非GUI模式：
```bash
./run-test.sh -2
```

GUI模式会消耗大量资源，影响测试结果的准确性。

### 2. 合理配置JVM参数

编辑`run-test.sh`脚本或设置环境变量：
```bash
export JVM_ARGS="-Xms2g -Xmx4g -XX:MaxMetaspaceSize=512m"
```

根据测试规模调整内存大小：
- 小规模测试（<100线程）: -Xms1g -Xmx2g
- 中等规模测试（100-500线程）: -Xms2g -Xmx4g
- 大规模测试（>500线程）: -Xms4g -Xmx8g

### 3. 优化线程数和循环次数

- **线程数**：应该根据系统资源和测试目标调整
- **循环次数**：设置足够的循环次数以获得稳定的结果
- **持续时间**：建议至少运行5-10分钟以获得可靠的结果

### 4. 监控系统资源

在测试期间监控以下资源：
- **CPU使用率**：不应超过80%
- **内存使用率**：确保有足够的可用内存
- **网络带宽**：避免网络瓶颈
- **磁盘I/O**：如果需要写入大量日志

### 5. 使用分布式测试

对于大规模测试（>1000线程），考虑使用JMeter分布式测试：
- 主节点控制测试
- 多个从节点执行测试
- 可以水平扩展测试能力

## 高级用法

### 1. 添加自定义指标

在JSR223 PostProcessor中添加自定义指标：

```groovy
// 在Send Metrics to InfluxDB脚本中添加
String customFields = fields + 
    ",customMetric1=" + someValue + "i" +
    ",customMetric2=" + anotherValue;
```

### 2. 创建自定义Grafana仪表盘

1. 打开Grafana UI
2. 创建新仪表盘
3. 添加面板，使用InfluxDB Flux查询
4. 导出JSON并更新`grafana-dashboards/jmeter-redis-dashboard.json`

### 3. 集成CI/CD流水线

可以将性能测试集成到CI/CD流水线中：
- 每次代码提交后自动运行性能测试
- 与历史结果比较
- 设置性能阈值告警

### 4. 生成HTML报告

JMeter可以生成详细的HTML报告：

```bash
# 在测试结束后生成报告
jmeter -g results/results_YYYYMMDD_HHMMSS.jtl -o results/report
```

## 停止服务

```bash
# 停止所有服务（保留数据）
./stop.sh

# 停止所有服务并删除数据
./stop.sh
# 当提示是否删除数据卷时，输入 'y'
```

## 扩展功能

可以考虑添加以下扩展：

1. **更多Redis操作**：
   - Redis Hash操作
   - Redis Set操作
   - Redis Sorted Set操作
   - Redis Stream操作
   - Redis Pub/Sub操作

2. **高级监控**：
   - 添加服务器性能指标收集（CPU、内存、磁盘、网络）
   - 集成Prometheus和Node Exporter
   - 添加告警规则和通知

3. **自动化**：
   - CI/CD集成（Jenkins、GitLab CI、GitHub Actions）
   - 定时性能测试
   - 结果比较和回归检测
   - 自动生成报告和趋势分析

4. **报告生成**：
   - 增强HTML报告
   - PDF报告生成
   - 邮件通知
   - Slack/Teams集成

## 常见问题解答

### Q1: 为什么推荐使用JSR223版本的测试计划？

**A**: JSR223版本有以下优势：
1. **兼容性更好**：不依赖特定JMeter版本的内置监听器
2. **更灵活**：可以自定义数据发送逻辑
3. **更可靠**：使用标准的HTTP协议发送数据到InfluxDB
4. **更容易调试**：所有逻辑都在Groovy脚本中，可以方便地添加日志和调试

### Q2: 如何修改测试计划以适应不同的Redis环境？

**A**: 可以通过以下方式修改：
1. 修改`.env`文件中的`REDIS_HOST`和`REDIS_PORT`
2. 如果需要密码认证，修改JSR223 PreProcessor中的连接逻辑：
   ```groovy
   // 添加密码认证
   JedisPool jedisPool = new JedisPool(poolConfig, redisHost, redisPort, 5000, "your-redis-password");
   ```

### Q3: 如何监控测试进度？

**A**: 可以通过以下方式监控：
1. 查看JMeter控制台输出
2. 查看JMeter日志文件（`results/jmeter_*.log`）
3. 在Grafana中查看实时指标
4. 使用`redis-cli monitor`查看Redis操作

### Q4: 测试结果存储在哪里？

**A**: 测试结果存储在多个位置：
1. **JMeter结果文件**：`results/results_*.jtl`
2. **JMeter日志**：`results/jmeter_*.log`
3. **InfluxDB**：时间序列数据存储在InfluxDB中
4. **Grafana**：通过Grafana查询和展示InfluxDB中的数据

### Q5: 如何比较多次测试的结果？

**A**: 可以通过以下方式比较：
1. 保存每次测试的`.jtl`文件
2. 使用JMeter生成HTML报告进行比较
3. 在Grafana中查看历史趋势
4. 可以考虑使用专业的性能测试结果分析工具

## 许可证

MIT License

## 贡献

欢迎提交Issue和Pull Request来改进这个项目。

## 技术支持

如果遇到问题，请检查：
1. 本文档的故障排除指南
2. JMeter官方文档: https://jmeter.apache.org/usermanual/index.html
3. Redis官方文档: https://redis.io/documentation
4. InfluxDB官方文档: https://docs.influxdata.com/influxdb/v2.7/
5. Grafana官方文档: https://grafana.com/docs/grafana/latest/
