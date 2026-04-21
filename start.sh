#!/bin/bash

# 启动所有服务
echo "Starting Redis, InfluxDB, and Grafana services..."
docker-compose up -d

echo "Waiting for services to start..."
sleep 10

# 检查服务状态
echo "Checking service status..."
docker-compose ps

echo ""
echo "Services started successfully!"
echo ""
echo "Access URLs:"
echo "  - Redis: localhost:6379"
echo "  - InfluxDB: http://localhost:8086 (admin/admin12345)"
echo "  - Grafana: http://localhost:3000 (admin/admin123)"
echo ""
echo "To stop services, run: ./stop.sh"
echo "To run JMeter tests, run: ./run-test.sh"
