#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Network Topology Diagram Generator
Generate network topology diagram focusing on network connections and port mappings
"""

from diagrams import Diagram, Cluster, Edge
from diagrams.onprem.network import Nginx, Internet
from diagrams.onprem.client import Users
from diagrams.onprem.database import MySQL
from diagrams.onprem.inmemory import Redis
from diagrams.onprem.queue import RabbitMQ
from diagrams.generic.storage import Storage
from diagrams.onprem.compute import Server
from diagrams.onprem.security import Vault
from diagrams.generic.network import Subnet, Router, Firewall
from diagrams.generic.device import Mobile, Tablet

def create_network_topology():
    """Create network topology diagram"""
    
    with Diagram("Network Topology & Port Mapping", show=False, direction="TB", 
                 filename="deploy/network_topology", 
                 graph_attr={"fontsize": "13", "bgcolor": "white"}):
        
        # External Network
        with Cluster("External Network"):
            internet = Internet("Internet")
            with Cluster("Client Access"):
                users = Users("Web Users")
                mobile = Mobile("Mobile Users")
                admin = Tablet("Admin Users")
        
        # Host Machine Network
        with Cluster("Host Machine (Linux Server)"):
            # Firewall & Port Mapping
            with Cluster("Network Interface"):
                firewall = Firewall("Host Firewall")
                with Cluster("Port Mapping"):
                    port_80 = Router("80 → 80\nHTTP")
                    port_443 = Router("443 → 443\nHTTPS")
                    port_3306 = Router("3306 → 3306\nMySQL")
                    port_6379 = Router("6379 → 6379\nRedis")
                    port_5672 = Router("5672 → 5672\nRabbitMQ")
                    port_15672 = Router("15672 → 15672\nRabbitMQ UI")
                    port_9000 = Router("9000 → 9000\nMinIO API")
                    port_9001 = Router("9001 → 9001\nMinIO Console")
            
            # Docker Network
            with Cluster("Docker Network: business-network"):
                docker_net = Subnet("172.20.0.0/16\nBridge Network")
                
                # Gateway
                nginx = Nginx("nginx-prod\n172.20.0.x\nReverse Proxy")
                ssl_cert = Vault("SSL Certificates\nLet's Encrypt")
                
                # Application Services
                with Cluster("Application Services"):
                    oa = Server("OA System\n172.20.0.x:8088")
                    erp = Server("ERP System\n172.20.0.x:8080/9999")
                    crm = Server("CRM System\n172.20.0.x:8081/48081")
                    mes = Server("MES System\n172.20.0.x:80/8082")
                
                # Data Services
                with Cluster("Data Services"):
                    mysql = MySQL("MySQL\n172.20.0.x:3306\n4 Databases")
                    redis = Redis("Redis\n172.20.0.x:6379\n3 Databases")
                
                # Middleware Services
                with Cluster("Middleware Services"):
                    rabbitmq = RabbitMQ("RabbitMQ\n172.20.0.x:5672")
                    minio = Storage("MinIO\n172.20.0.x:9000")
            
            # Persistent Storage
            storage = Storage("Host Storage\n./data/*")
        
        # External Connections
        internet >> firewall
        [users, mobile, admin] >> internet
        
        # Port Forwarding
        firewall >> [port_80, port_443, port_3306, port_6379, port_5672, port_15672, port_9000, port_9001]
        
        # SSL and Gateway
        ssl_cert >> nginx
        port_80 >> nginx
        port_443 >> nginx
        
        # Direct Service Access
        port_3306 >> mysql
        port_6379 >> redis
        port_5672 >> rabbitmq
        port_15672 >> Edge(label="Admin UI") >> rabbitmq
        port_9000 >> minio
        port_9001 >> Edge(label="Console") >> minio
        
        # Internal Network Flow
        nginx >> Edge(label="Domain Routing") >> [oa, erp, crm, mes]
        
        # Service Dependencies
        [oa, erp, crm, mes] >> Edge(label="Database") >> mysql
        [erp, crm, mes] >> Edge(label="Cache") >> redis
        mes >> Edge(label="Message Queue") >> rabbitmq
        mes >> Edge(label="File Storage") >> minio
        
        # Network Membership
        [nginx, oa, erp, crm, mes, mysql, redis, rabbitmq, minio] >> docker_net
        
        # Data Persistence
        [mysql, redis, rabbitmq, minio] >> Edge(label="Bind Mount") >> storage

if __name__ == "__main__":
    create_network_topology()
    print("Network topology diagram generated: deploy/network_topology.png") 