#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Business System Deployment Architecture Diagram Generator
Generate professional architecture diagrams using diagrams library
"""

from diagrams import Diagram, Cluster, Edge
from diagrams.onprem.network import Nginx
from diagrams.onprem.client import Users
from diagrams.onprem.database import MySQL
from diagrams.onprem.inmemory import Redis
from diagrams.onprem.queue import RabbitMQ
from diagrams.generic.storage import Storage, Storage as MinIO
from diagrams.onprem.compute import Server
from diagrams.onprem.security import Vault as SSL
from diagrams.generic.network import Subnet

def create_architecture_diagram():
    """Create deployment architecture diagram"""
    
    with Diagram("Business System Deployment Architecture", show=False, direction="TB", 
                 filename="deploy/architecture", graph_attr={"fontsize": "16"}):
        
        # External Users
        with Cluster("External Access"):
            users = Users("User Access\nHTTPS Domains")
        
        # Gateway Layer
        with Cluster("Gateway Layer"):
            nginx = Nginx("Nginx Reverse Proxy\nSSL Termination+Load Balancing\n:80/:443")
            ssl_cert = SSL("Let's Encrypt\nSSL Certificate Auto-Renewal")
        
        # Application Layer
        with Cluster("Application Layer"):
            with Cluster("OA System"):
                oa = Server("OA Application\noa.llszone.com\n:8088")
            
            with Cluster("ERP System"):
                erp_fe = Server("ERP Frontend\n:8080")
                erp_be = Server("ERP Backend\n:9999")
            
            with Cluster("CRM System"):
                crm_fe = Server("CRM Frontend\n:8081")
                crm_be = Server("CRM Backend\n:48081")
            
            with Cluster("MES System"):
                mes_fe = Server("MES Frontend\n:80")
                mes_be = Server("MES Backend\n:8082")
        
        # Middleware Layer
        with Cluster("Middleware Layer"):
            rabbitmq = RabbitMQ("RabbitMQ\nMES Message Queue\n:5672/:15672")
            minio = MinIO("MinIO\nMES File Storage\n:9000/:9001")
        
        # Data Layer
        with Cluster("Data Layer"):
            mysql = MySQL("MySQL 5.7\nShared Database\n:3306\n4 Business Databases")
            redis = Redis("Redis 6\nShared Cache\n:6379\n3 Business Databases")
        
        # Persistence Layer
        with Cluster("Data Persistence"):
            storage = Storage("Host Directory\n./data/*\nBind Mount")
        
        # Network Layer
        with Cluster("Docker Network"):
            network = Subnet("business-network\n172.20.0.0/16")
        
        # Connection Relationships
        users >> Edge(label="HTTPS") >> nginx
        ssl_cert >> nginx
        
        # Gateway to Application Connections
        nginx >> Edge(label="oa.llszone.com") >> oa
        nginx >> Edge(label="erp.llszone.com") >> erp_fe
        nginx >> Edge(label="crm.llszone.com") >> crm_fe
        nginx >> Edge(label="mes.llszone.com") >> mes_fe
        
        # Frontend to Backend Connections
        erp_fe >> erp_be
        crm_fe >> crm_be
        mes_fe >> mes_be
        
        # Middleware Connections
        mes_be >> rabbitmq
        mes_be >> minio
        
        # Database Connections
        oa >> mysql
        erp_be >> mysql
        crm_be >> mysql
        mes_be >> mysql
        
        # Cache Connections
        erp_be >> redis
        crm_be >> redis
        mes_be >> redis
        
        # Persistence Connections
        mysql >> storage
        redis >> storage
        rabbitmq >> storage
        minio >> storage
        oa >> storage
        erp_be >> storage
        crm_be >> storage
        mes_be >> storage
        
        # Network Connections
        [nginx, oa, erp_fe, erp_be, crm_fe, crm_be, mes_fe, mes_be, 
         mysql, redis, rabbitmq, minio] >> network

if __name__ == "__main__":
    create_architecture_diagram()
    print("Architecture diagram generated: deploy/architecture.png") 