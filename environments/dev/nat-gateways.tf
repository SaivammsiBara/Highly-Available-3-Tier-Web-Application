# Elastic IP - AZ1
resource "aws_eip" "nat_az1" {
  domain = "vpc"

  tags = {
    Name = "Baraluxe-NAT-EIP-AZ1"
  }
}

# Elastic IP - AZ2
resource "aws_eip" "nat_az2" {
  domain = "vpc"

  tags = {
    Name = "Baraluxe-NAT-EIP-AZ2"
  }
}

# NAT Gateway - AZ1
resource "aws_nat_gateway" "az1" {
  allocation_id = aws_eip.nat_az1.id
  subnet_id     = aws_subnet.public_az1.id

  tags = {
    Name = "Baraluxe-NAT-AZ1"
  }

  depends_on = [aws_internet_gateway.main]
}

# NAT Gateway - AZ2
resource "aws_nat_gateway" "az2" {
  allocation_id = aws_eip.nat_az2.id
  subnet_id     = aws_subnet.public_az2.id

  tags = {
    Name = "Baraluxe-NAT-AZ2"
  }

  depends_on = [aws_internet_gateway.main]
}
