#!/usr/bin/env bash
# Triển khai hạ tầng bằng CloudFormation (nested stacks).
# Cách dùng:  ./cloudformation/deploy.sh
# Có thể ghi đè cấu hình bằng biến môi trường, ví dụ:
#   AWS_REGION=us-east-1 STACK_NAME=nt548-lab2-cfn ALLOWED_SSH_CIDR=1.2.3.4/32 ./cloudformation/deploy.sh
set -euo pipefail
cd "$(dirname "$0")"

REGION="${AWS_REGION:-ap-southeast-2}"
STACK_NAME="${STACK_NAME:-nt548-lab2-cfn}"
PROJECT_NAME="${PROJECT_NAME:-nt548-lab2-cfn}"
KEY_NAME="${KEY_NAME:-nt548-lab2-cfn-key}"
PUBLIC_KEY_PATH="${PUBLIC_KEY_PATH:-$HOME/.ssh/nt548-lab1.pub}"
INSTANCE_TYPE="${INSTANCE_TYPE:-t3.micro}"

# Tự phát hiện IP public của bạn. Gọi checkip nhiều lần vì một số mạng (router 2 đường WAN)
# luân phiên giữa nhiều IP đi ra; lấy tối đa 2 IP khác nhau.
if [ -z "${ALLOWED_SSH_CIDR:-}" ]; then
  IPS=""
  for _ in 1 2 3 4 5 6 7 8; do
    ip="$(curl -s --max-time 5 https://checkip.amazonaws.com | tr -d '[:space:]')"
    if [ -n "$ip" ]; then
      case ",$IPS," in
        *",$ip,"*) ;;
        *) IPS="${IPS:+$IPS,}$ip" ;;
      esac
    fi
    sleep 1
  done
  ALLOWED_SSH_CIDR="$(echo "$IPS" | cut -d, -f1)/32"
  SECOND_IP="$(echo "$IPS" | cut -s -d, -f2)"
  if [ -n "$SECOND_IP" ] && [ -z "${ALLOWED_SSH_CIDR_2:-}" ]; then
    ALLOWED_SSH_CIDR_2="${SECOND_IP}/32"
  fi
  if [ -n "$(echo "$IPS" | cut -s -d, -f3)" ]; then
    echo "CẢNH BÁO: phát hiện hơn 2 IP đi ra ($IPS), chỉ dùng 2 IP đầu."
  fi
fi
ALLOWED_SSH_CIDR_2="${ALLOWED_SSH_CIDR_2:-}"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="${CFN_BUCKET:-nt548-lab2-cfn-${ACCOUNT_ID}-${REGION}}"

if [ -z "${AVAILABILITY_ZONE:-}" ]; then
  # shellcheck disable=SC2016
  AVAILABILITY_ZONE="$(aws ec2 describe-availability-zones --region "$REGION" \
    --query 'AvailabilityZones[?State==`available`]|[0].ZoneName' --output text)"
fi

echo "==> Region           : $REGION"
echo "==> Stack            : $STACK_NAME"
echo "==> AZ               : $AVAILABILITY_ZONE"
echo "==> SSH cho phép từ  : $ALLOWED_SSH_CIDR ${ALLOWED_SSH_CIDR_2}"
echo "==> S3 bucket        : $BUCKET"

# 1. Kiểm tra cú pháp template (nếu đã cài cfn-lint)
if command -v cfn-lint >/dev/null 2>&1; then
  echo "==> [1/5] cfn-lint"
  cfn-lint -i W3002 -- main.yaml modules/*.yaml
else
  echo "==> [1/5] Bỏ qua cfn-lint (chưa cài: pip install cfn-lint)"
fi

# 2. Import SSH public key thành EC2 Key Pair (nếu chưa có)
echo "==> [2/5] Key pair $KEY_NAME"
if ! aws ec2 describe-key-pairs --key-names "$KEY_NAME" --region "$REGION" >/dev/null 2>&1; then
  aws ec2 import-key-pair --key-name "$KEY_NAME" \
    --public-key-material "fileb://$PUBLIC_KEY_PATH" --region "$REGION" >/dev/null
  echo "    Đã import key pair"
else
  echo "    Key pair đã tồn tại"
fi

# 3. S3 bucket chứa template của các module (nested stack bắt buộc template nằm trên S3)
echo "==> [3/5] S3 bucket $BUCKET"
if ! aws s3api head-bucket --bucket "$BUCKET" >/dev/null 2>&1; then
  if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" >/dev/null
  else
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
      --create-bucket-configuration LocationConstraint="$REGION" >/dev/null
  fi
  echo "    Đã tạo bucket"
fi

# 4. Đóng gói: upload modules/*.yaml lên S3 và thay TemplateURL bằng URL S3
echo "==> [4/5] aws cloudformation package"
aws cloudformation package \
  --template-file main.yaml \
  --s3-bucket "$BUCKET" \
  --s3-prefix "$STACK_NAME" \
  --output-template-file packaged.yaml \
  --region "$REGION" >/dev/null

# 5. Triển khai
echo "==> [5/5] aws cloudformation deploy (mất khoảng 5-8 phút, chủ yếu chờ NAT Gateway)"
aws cloudformation deploy \
  --template-file packaged.yaml \
  --stack-name "$STACK_NAME" \
  --region "$REGION" \
  --no-fail-on-empty-changeset \
  --parameter-overrides \
    ProjectName="$PROJECT_NAME" \
    AvailabilityZone="$AVAILABILITY_ZONE" \
    AllowedSshCidr="$ALLOWED_SSH_CIDR" \
    AllowedSshCidr2="$ALLOWED_SSH_CIDR_2" \
    KeyName="$KEY_NAME" \
    InstanceType="$INSTANCE_TYPE"

echo
echo "==> Outputs:"
aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
  --query 'Stacks[0].Outputs[].[OutputKey,OutputValue]' --output table
