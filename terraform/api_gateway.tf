
# HTTP API Gateway
resource "aws_apigatewayv2_api" "students" {
  name          = "${var.project_name}-${var.environment}-api"
  protocol_type = "HTTP"

  cors_configuration {
    allow_origins = [var.frontend_origin]
    allow_methods = ["GET", "POST", "OPTIONS"]
    allow_headers = ["content-type"]
    max_age       = 300
  }

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# Signup Lambda integration
resource "aws_apigatewayv2_integration" "signup" {
  api_id                 = aws_apigatewayv2_api.students.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.signup_students.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
}

# List Lambda integration
resource "aws_apigatewayv2_integration" "list" {
  api_id                 = aws_apigatewayv2_api.students.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.list_students.invoke_arn
  integration_method     = "POST"
  payload_format_version = "2.0"
}

# POST /students
resource "aws_apigatewayv2_route" "signup" {
  api_id    = aws_apigatewayv2_api.students.id
  route_key = "POST /students"
  target    = "integrations/${aws_apigatewayv2_integration.signup.id}"
}

# GET /students
resource "aws_apigatewayv2_route" "list" {
  api_id    = aws_apigatewayv2_api.students.id
  route_key = "GET /students"
  target    = "integrations/${aws_apigatewayv2_integration.list.id}"
}

# Default stage with automatic deployment
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.students.id
  name        = "$default"
  auto_deploy = true
}

# Allow API Gateway to invoke signup Lambda
resource "aws_lambda_permission" "api_signup" {
  statement_id  = "AllowAPIGatewayInvokeSignup"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.signup_students.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.students.execution_arn}/*/*"
}

# Allow API Gateway to invoke list Lambda
resource "aws_lambda_permission" "api_list" {
  statement_id  = "AllowAPIGatewayInvokeList"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.list_students.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.students.execution_arn}/*/*"
}

