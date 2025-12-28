locals {
  instance_type="t2.micro"
  region="us-east-1"
  env="dev"
#extra examples of locals
  bucket_name="${local.env}-${local.region}-bucket"
  instance_count=length(var.subnets)*2 #if 2 subnets then 4 instances
  key_name = linuxkey
}

# variable "region" {
#   default = "us-east-1"
# }
# variable "instance_type" {
#   default = "t2.micro"
# }
# variable "key_name" {
#   default = "linuxkey"
# }
variable "subnets" {
  default = []
}
variable "allowed_cidrs" {
  description = "ist of CIDR Blocks allowed to access"
  type = list(string)
  default = [ "0.0.0.0/0" ]
}