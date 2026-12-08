# Public Subnet Associations
resource "aws_route_table_association" "public_az1" {
  subnet_id      = aws_subnet.public_az1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_az2" {
  subnet_id      = aws_subnet.public_az2.id
  route_table_id = aws_route_table.public.id
}

# Application Private Subnet Associations
resource "aws_route_table_association" "app_private_az1" {
  subnet_id      = aws_subnet.app_private_az1.id
  route_table_id = aws_route_table.app_private_az1.id
}

resource "aws_route_table_association" "app_private_az2" {
  subnet_id      = aws_subnet.app_private_az2.id
  route_table_id = aws_route_table.app_private_az2.id
}

# Database Private Subnet Associations
resource "aws_route_table_association" "db_private_az1" {
  subnet_id      = aws_subnet.db_private_az1.id
  route_table_id = aws_route_table.db_private.id
}

resource "aws_route_table_association" "db_private_az2" {
  subnet_id      = aws_subnet.db_private_az2.id
  route_table_id = aws_route_table.db_private.id
}
