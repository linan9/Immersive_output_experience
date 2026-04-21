#!/bin/bash

# 停止所有服务
echo "Stopping Redis, InfluxDB, and Grafana services..."
docker-compose down

# 询问是否删除数据卷
read -p "Do you want to delete all data volumes? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]
then
    echo "Deleting all data volumes..."
    docker-compose down -v
    echo "All data volumes deleted."
else
    echo "Data volumes preserved."
fi

echo "All services stopped successfully!"
