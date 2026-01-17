data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_security_group" "ec2_sg" {
  name        = "cloudwatch-demo-ec2-sg"
  description = "Allow outbound traffic"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Allow SSH if needed for debugging, but sticking to Session Manager pattern or just User Data logic
  # For this demo, no ingress needed if we trust User Data to install everything and send metrics out.
  # However, for manual verification via SSH, we would need port 22. 
  # Plan says: "SSH into EC2 (or use Session Manager)".
  # Adding SSH Access just in case, but won't attach key pair in this specific file unless needed.
  # User didn't provide key, so I'll rely on Session Manager (which needs outbound 443) or just Trust the automation.
  # I'll add ingress 22 just in for potential future use if User adds key.
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "app" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.public.id
  iam_instance_profile = aws_iam_instance_profile.ec2_profile.name
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]

  # User Data to install Agent and Stress tool
  user_data = <<-EOF
              #!/bin/bash
              dnf install -y amazon-cloudwatch-agent stress

              # Configure CloudWatch Agent
              cat <<EOT > /opt/aws/amazon-cloudwatch-agent/bin/config.json
              {
                "agent": {
                  "metrics_collection_interval": 60,
                  "run_as_user": "root"
                },
                "metrics": {
                  "append_dimensions": {
                    "InstanceId": "\$${aws:InstanceId}",
                    "InstanceType": "\$${aws:InstanceType}"
                  },
                  "metrics_collected": {
                    "disk": {
                      "measurement": [
                        "used_percent"
                      ],
                      "metrics_collection_interval": 60,
                      "resources": [
                        "/"
                      ]
                    },
                    "mem": {
                      "measurement": [
                        "mem_used_percent"
                      ],
                      "metrics_collection_interval": 60
                    }
                  }
                }
              }
              EOT

              /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/bin/config.json

              # Create stress script
              echo '#!/bin/bash' > /home/ec2-user/stress_cpu.sh
              echo 'stress --cpu 1 --timeout 300' >> /home/ec2-user/stress_cpu.sh
              chmod +x /home/ec2-user/stress_cpu.sh
              EOF

  tags = {
    Name = "cloudwatch-demo-instance"
  }
}
