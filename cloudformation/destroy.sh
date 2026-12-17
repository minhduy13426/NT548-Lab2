#!/usr/bin/env bash
# Xoá toàn bộ hạ tầng CloudFormation để không bị tính phí (NAT Gateway + EIP tính tiền theo giờ).
# Cách dùng: ./cloudformation/destroy.sh
#   CLEANUP_ALL=1 ./cloudformation/destroy.sh   # xoá thêm key pair và S3 bucket
set -euo pipefail

REGION="${AWS_REGION:-ap-southeast-2}"
STACK_NAME="${STACK_NAME:-nt548-lab2-cfn}"
KEY_NAME="${KEY_NAME:-nt548-lab2-cfn-key}"

echo "==> Xoá stack $STACK_NAME ..."
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"
echo "    Đã xoá stack"

if [ "${CLEANUP_ALL:-0}" = "1" ]; then
  ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
  BUCKET="${CFN_BUCKET:-nt548-lab2-cfn-${ACCOUNT_ID}-${REGION}}"
  aws ec2 delete-key-pair --key-name "$KEY_NAME" --region "$REGION" || true
  aws s3 rb "s3://$BUCKET" --force --region "$REGION" || true
  echo "    Đã xoá key pair và bucket"
fi
