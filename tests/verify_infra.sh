#!/usr/bin/env bash
# =============================================================================
# Test cases kiểm tra hạ tầng THẬT đã được triển khai trên AWS.
# Dùng chung cho cả Terraform và CloudFormation.
#
# Cách dùng:
#   ./tests/verify_infra.sh terraform
#   ./tests/verify_infra.sh cloudformation [stack-name]
#
# Biến môi trường tuỳ chọn:
#   SSH_KEY=~/.ssh/nt548-lab1   đường dẫn private key
#   SKIP_SSH=1                  bỏ qua các test SSH (TC13-TC15)
#   AWS_REGION=us-east-1        region (CloudFormation)
#
# Tương thích bash 3.2 (macOS) và bash 5 (Linux).
# =============================================================================
set -uo pipefail

MODE="${1:-}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/nt548-lab1}"

PASS=0
FAIL=0

green() { printf '\033[32m%s\033[0m' "$1"; }
red()   { printf '\033[31m%s\033[0m' "$1"; }

pass() { PASS=$((PASS + 1)); printf '  %s %s\n' "$(green '[PASS]')" "$1"; }
fail() {
  FAIL=$((FAIL + 1))
  printf '  %s %s\n' "$(red '[FAIL]')" "$1"
  if [ -n "${2:-}" ]; then printf '         %s\n' "$2"; fi
}

# expect_eq "<tên test>" "<giá trị mong đợi>" "<giá trị thực tế>"
expect_eq() {
  if [ "$3" = "$2" ]; then pass "$1"; else fail "$1" "mong đợi='$2'  thực tế='$3'"; fi
}

# expect_not_empty "<tên test>" "<giá trị>"
expect_not_empty() {
  if [ -n "$2" ] && [ "$2" != "None" ]; then pass "$1"; else fail "$1" "giá trị rỗng"; fi
}

section() { printf '\n== %s ==\n' "$1"; }

# ----------------------------------------------------------------------------
# 1. Đọc ID tài nguyên từ output của Terraform hoặc CloudFormation
# ----------------------------------------------------------------------------
case "$MODE" in
  terraform)
    command -v terraform >/dev/null || { echo "Chưa cài terraform"; exit 2; }
    tf() { terraform -chdir="$ROOT/terraform" output -raw "$1" 2>/dev/null; }
    REGION="$(tf aws_region)"
    VPC_ID="$(tf vpc_id)"
    PUBLIC_SUBNET_ID="$(tf public_subnet_id)"
    PRIVATE_SUBNET_ID="$(tf private_subnet_id)"
    IGW_ID="$(tf internet_gateway_id)"
    DEFAULT_SG_ID="$(tf default_security_group_id)"
    NAT_ID="$(tf nat_gateway_id)"
    NAT_IP="$(tf nat_public_ip)"
    PUBLIC_RT_ID="$(tf public_route_table_id)"
    PRIVATE_RT_ID="$(tf private_route_table_id)"
    PUBLIC_SG_ID="$(tf public_ec2_sg_id)"
    PRIVATE_SG_ID="$(tf private_ec2_sg_id)"
    ALLOWED_CIDRS="$(tf allowed_ssh_cidrs)"
    PUBLIC_INSTANCE_ID="$(tf public_instance_id)"
    PUBLIC_IP="$(tf public_instance_public_ip)"
    PRIVATE_INSTANCE_ID="$(tf private_instance_id)"
    PRIVATE_IP="$(tf private_instance_private_ip)"
    ;;
  cloudformation)
    REGION="${AWS_REGION:-us-east-1}"
    STACK="${2:-${STACK_NAME:-nt548-lab1-cfn}}"
    cfn() {
      aws cloudformation describe-stacks --stack-name "$STACK" --region "$REGION" \
        --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue | [0]" --output text 2>/dev/null
    }
    VPC_ID="$(cfn VpcId)"
    PUBLIC_SUBNET_ID="$(cfn PublicSubnetId)"
    PRIVATE_SUBNET_ID="$(cfn PrivateSubnetId)"
    IGW_ID="$(cfn InternetGatewayId)"
    DEFAULT_SG_ID="$(cfn DefaultSecurityGroupId)"
    NAT_ID="$(cfn NatGatewayId)"
    NAT_IP="$(cfn NatPublicIp)"
    PUBLIC_RT_ID="$(cfn PublicRouteTableId)"
    PRIVATE_RT_ID="$(cfn PrivateRouteTableId)"
    PUBLIC_SG_ID="$(cfn PublicEc2SecurityGroupId)"
    PRIVATE_SG_ID="$(cfn PrivateEc2SecurityGroupId)"
    ALLOWED_CIDRS="$(cfn AllowedSshCidrs)"
    PUBLIC_INSTANCE_ID="$(cfn PublicInstanceId)"
    PUBLIC_IP="$(cfn PublicInstancePublicIp)"
    PRIVATE_INSTANCE_ID="$(cfn PrivateInstanceId)"
    PRIVATE_IP="$(cfn PrivateInstancePrivateIp)"
    ;;
  *)
    echo "Cách dùng: $0 terraform | cloudformation [stack-name]"
    exit 2
    ;;
esac

if [ -z "$VPC_ID" ] || [ "$VPC_ID" = "None" ]; then
  echo "Không đọc được output. Bạn đã triển khai hạ tầng ($MODE) chưa?"
  exit 2
fi

export AWS_REGION="$REGION" AWS_DEFAULT_REGION="$REGION"
q() { aws "$@" --output text 2>/dev/null; }

echo "Kiểm tra hạ tầng [$MODE] tại region $REGION"

# ----------------------------------------------------------------------------
section "VPC"
# ----------------------------------------------------------------------------
expect_eq "TC01a VPC $VPC_ID ở trạng thái available" "available" \
  "$(q ec2 describe-vpcs --vpc-ids "$VPC_ID" --query 'Vpcs[0].State')"
expect_eq "TC01b VPC bật DNS hostnames" "True" \
  "$(q ec2 describe-vpc-attribute --vpc-id "$VPC_ID" --attribute enableDnsHostnames --query 'EnableDnsHostnames.Value')"

expect_eq "TC02a Public subnet thuộc VPC" "$VPC_ID" \
  "$(q ec2 describe-subnets --subnet-ids "$PUBLIC_SUBNET_ID" --query 'Subnets[0].VpcId')"
expect_eq "TC02b Public subnet tự cấp Public IP" "True" \
  "$(q ec2 describe-subnets --subnet-ids "$PUBLIC_SUBNET_ID" --query 'Subnets[0].MapPublicIpOnLaunch')"

expect_eq "TC03a Private subnet thuộc VPC" "$VPC_ID" \
  "$(q ec2 describe-subnets --subnet-ids "$PRIVATE_SUBNET_ID" --query 'Subnets[0].VpcId')"
expect_eq "TC03b Private subnet KHÔNG cấp Public IP" "False" \
  "$(q ec2 describe-subnets --subnet-ids "$PRIVATE_SUBNET_ID" --query 'Subnets[0].MapPublicIpOnLaunch')"

expect_eq "TC04a Internet Gateway gắn vào VPC" "$VPC_ID" \
  "$(q ec2 describe-internet-gateways --internet-gateway-ids "$IGW_ID" --query 'InternetGateways[0].Attachments[0].VpcId')"
expect_eq "TC04b Trạng thái gắn IGW là available" "available" \
  "$(q ec2 describe-internet-gateways --internet-gateway-ids "$IGW_ID" --query 'InternetGateways[0].Attachments[0].State')"

expect_eq "TC05a Default Security Group thuộc VPC" "$VPC_ID" \
  "$(q ec2 describe-security-groups --group-ids "$DEFAULT_SG_ID" --query 'SecurityGroups[0].VpcId')"
expect_eq "TC05b Default SG không mở inbound theo CIDR nào" "0" \
  "$(q ec2 describe-security-groups --group-ids "$DEFAULT_SG_ID" --query 'length(SecurityGroups[0].IpPermissions[].IpRanges[])')"

# ----------------------------------------------------------------------------
section "NAT Gateway"
# ----------------------------------------------------------------------------
expect_eq "TC06a NAT Gateway ở trạng thái available" "available" \
  "$(q ec2 describe-nat-gateways --nat-gateway-ids "$NAT_ID" --query 'NatGateways[0].State')"
expect_eq "TC06b NAT Gateway nằm trong Public subnet" "$PUBLIC_SUBNET_ID" \
  "$(q ec2 describe-nat-gateways --nat-gateway-ids "$NAT_ID" --query 'NatGateways[0].SubnetId')"
expect_not_empty "TC06c NAT Gateway có Elastic IP ($NAT_IP)" \
  "$(q ec2 describe-nat-gateways --nat-gateway-ids "$NAT_ID" --query 'NatGateways[0].NatGatewayAddresses[0].PublicIp')"

# ----------------------------------------------------------------------------
section "Route Tables"
# ----------------------------------------------------------------------------
expect_eq "TC07a Public RT: 0.0.0.0/0 -> Internet Gateway" "$IGW_ID" \
  "$(q ec2 describe-route-tables --route-table-ids "$PUBLIC_RT_ID" --query "RouteTables[0].Routes[?DestinationCidrBlock=='0.0.0.0/0'].GatewayId | [0]")"
expect_eq "TC07b Public RT gắn với Public subnet" "1" \
  "$(q ec2 describe-route-tables --route-table-ids "$PUBLIC_RT_ID" --query "length(RouteTables[0].Associations[?SubnetId=='$PUBLIC_SUBNET_ID'])")"

expect_eq "TC08a Private RT: 0.0.0.0/0 -> NAT Gateway" "$NAT_ID" \
  "$(q ec2 describe-route-tables --route-table-ids "$PRIVATE_RT_ID" --query "RouteTables[0].Routes[?DestinationCidrBlock=='0.0.0.0/0'].NatGatewayId | [0]")"
expect_eq "TC08b Route tới NAT đang active" "active" \
  "$(q ec2 describe-route-tables --route-table-ids "$PRIVATE_RT_ID" --query "RouteTables[0].Routes[?DestinationCidrBlock=='0.0.0.0/0'].State | [0]")"
expect_eq "TC08c Private RT gắn với Private subnet" "1" \
  "$(q ec2 describe-route-tables --route-table-ids "$PRIVATE_RT_ID" --query "length(RouteTables[0].Associations[?SubnetId=='$PRIVATE_SUBNET_ID'])")"

# ----------------------------------------------------------------------------
section "Security Groups"
# ----------------------------------------------------------------------------
expect_eq "TC09a Public EC2 SG chỉ có 1 luật inbound" "1" \
  "$(q ec2 describe-security-groups --group-ids "$PUBLIC_SG_ID" --query 'length(SecurityGroups[0].IpPermissions)')"
expect_eq "TC09b Luật inbound là TCP port 22" "tcp	22	22" \
  "$(q ec2 describe-security-groups --group-ids "$PUBLIC_SG_ID" --query 'SecurityGroups[0].IpPermissions[0].[IpProtocol,FromPort,ToPort]')"
# So sánh tập IP (đã sắp xếp) được phép trên SG với cấu hình
# shellcheck disable=SC2020
sorted_list() { tr ',\t ' '\n\n\n' | grep -v '^$' | sort | paste -sd, -; }
expect_eq "TC09c SSH chỉ cho phép từ $ALLOWED_CIDRS" "$(printf '%s' "$ALLOWED_CIDRS" | sorted_list)" \
  "$(q ec2 describe-security-groups --group-ids "$PUBLIC_SG_ID" --query 'SecurityGroups[0].IpPermissions[0].IpRanges[].CidrIp' | sorted_list)"
expect_eq "TC09d Không mở SSH cho 0.0.0.0/0" "0" \
  "$(q ec2 describe-security-groups --group-ids "$PUBLIC_SG_ID" --query "length(SecurityGroups[0].IpPermissions[].IpRanges[?CidrIp=='0.0.0.0/0'][])")"

# shellcheck disable=SC2016
expect_eq "TC10a Private EC2 SG: SSH chỉ từ Public EC2 SG" "$PUBLIC_SG_ID" \
  "$(q ec2 describe-security-groups --group-ids "$PRIVATE_SG_ID" --query 'SecurityGroups[0].IpPermissions[?FromPort==`22`].UserIdGroupPairs[].GroupId | [0]')"
expect_eq "TC10b Private EC2 SG không mở inbound theo CIDR" "0" \
  "$(q ec2 describe-security-groups --group-ids "$PRIVATE_SG_ID" --query 'length(SecurityGroups[0].IpPermissions[].IpRanges[])')"

# ----------------------------------------------------------------------------
section "EC2"
# ----------------------------------------------------------------------------
inst() { q ec2 describe-instances --instance-ids "$1" --query "Reservations[0].Instances[0].$2"; }

expect_eq "TC11a Public EC2 đang running" "running" "$(inst "$PUBLIC_INSTANCE_ID" State.Name)"
expect_eq "TC11b Public EC2 nằm trong Public subnet" "$PUBLIC_SUBNET_ID" "$(inst "$PUBLIC_INSTANCE_ID" SubnetId)"
expect_eq "TC11c Public EC2 có Public IP $PUBLIC_IP" "$PUBLIC_IP" "$(inst "$PUBLIC_INSTANCE_ID" PublicIpAddress)"
expect_eq "TC11d Public EC2 gắn Public EC2 SG" "$PUBLIC_SG_ID" "$(inst "$PUBLIC_INSTANCE_ID" 'SecurityGroups[0].GroupId')"

expect_eq "TC12a Private EC2 đang running" "running" "$(inst "$PRIVATE_INSTANCE_ID" State.Name)"
expect_eq "TC12b Private EC2 nằm trong Private subnet" "$PRIVATE_SUBNET_ID" "$(inst "$PRIVATE_INSTANCE_ID" SubnetId)"
expect_eq "TC12c Private EC2 KHÔNG có Public IP" "None" "$(inst "$PRIVATE_INSTANCE_ID" PublicIpAddress)"
expect_eq "TC12d Private EC2 gắn Private EC2 SG" "$PRIVATE_SG_ID" "$(inst "$PRIVATE_INSTANCE_ID" 'SecurityGroups[0].GroupId')"

expect_eq "TC12e Public EC2 bắt buộc IMDSv2" "required" "$(inst "$PUBLIC_INSTANCE_ID" MetadataOptions.HttpTokens)"
expect_eq "TC12f Private EC2 bắt buộc IMDSv2" "required" "$(inst "$PRIVATE_INSTANCE_ID" MetadataOptions.HttpTokens)"

# ----------------------------------------------------------------------------
section "Kết nối thực tế (SSH)"
# ----------------------------------------------------------------------------
if [ "${SKIP_SSH:-0}" = "1" ]; then
  echo "  (bỏ qua vì SKIP_SSH=1)"
elif [ ! -f "$SSH_KEY" ]; then
  fail "TC13-15 Không tìm thấy private key $SSH_KEY" "đặt SSH_KEY=/đường/dẫn/key"
else
  SSH_OPTS="-i $SSH_KEY -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=10 -o BatchMode=yes -o LogLevel=ERROR"
  PROXY="ssh $SSH_OPTS -W %h:%p ec2-user@$PUBLIC_IP"

  # Instance mới tạo cần 1-2 phút để sshd sẵn sàng => thử lại tối đa 10 lần
  out=""
  i=1
  while [ $i -le 10 ]; do
    # shellcheck disable=SC2086
    out="$(ssh $SSH_OPTS "ec2-user@$PUBLIC_IP" 'echo connected' 2>/dev/null)" && break
    echo "  ... chờ Public EC2 sẵn sàng SSH (lần $i/10)"
    sleep 15
    i=$((i + 1))
  done
  expect_eq "TC13 SSH từ máy bạn vào Public EC2" "connected" "$out"

  # shellcheck disable=SC2086
  out="$(ssh $SSH_OPTS -o ProxyCommand="$PROXY" "ec2-user@$PRIVATE_IP" 'echo connected' 2>/dev/null)"
  expect_eq "TC14 SSH vào Private EC2 thông qua Public EC2 (bastion)" "connected" "$out"

  # shellcheck disable=SC2086
  out="$(ssh $SSH_OPTS -o ProxyCommand="$PROXY" "ec2-user@$PRIVATE_IP" \
    'curl -s --max-time 10 https://checkip.amazonaws.com' 2>/dev/null | tr -d '[:space:]')"
  expect_eq "TC15 Private EC2 ra Internet qua NAT (IP đi ra = IP của NAT)" "$NAT_IP" "$out"
fi

# ----------------------------------------------------------------------------
printf '\n== KẾT QUẢ: %s passed, %s failed ==\n' "$(green "$PASS")" "$(red "$FAIL")"
[ "$FAIL" -eq 0 ]
