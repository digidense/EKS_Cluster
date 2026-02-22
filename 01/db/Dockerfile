FROM amazonlinux:2023
MAINTAINER sajin_and_team
COPY mongo.repo /etc/yum.repos.d
RUN yum -y install mongodb-org
RUN mkdir -p /data/db
EXPOSE 27017
CMD [ "mongod", "--bind_ip_all" ]
