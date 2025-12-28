#!/bin/bash
# update packages
apt-get update -y
apt-get install docker.io docker-compose

#  enable docker service
systemctl enable docker
systemctl start docker

mkdir -p /opt/elk
cd /opt/elk

cat <<EOF > docker-compose.yml
services:
  elasticsearch:
    image: docker.elastic.co/elasticsearch/elasticsearch:9.2.3
    container_name: elasticsearch
    environment:
      - discovery.type=single-node
      - ES_JAVA_OPTS=-Xm512m -Xm512m 
    ports:
    - "9200:9200"
    networks:
      - elk
  
  logstash:
    image: docker.elastic.co/logstash/logstash:9.2.3
    container_name: logstash
    ports:
    - "5044:5044"
    depends_on:
      - elasticsearch
    networks:
      - elk

  kibana:
    image: docker.elastic.co/kibana/kibana:9.2.3
    container_name: kibana
    ports:
    - "5601:5601"
    networks:
      - elk
    depends_on:
      - elasticsearch

networks:
  elk:
EOF

#  start elk
docker-compose up -d
