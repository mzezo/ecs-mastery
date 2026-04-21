#!/usr/bin/env bash
# Check that you have the tools needed to run the labs in this curriculum.
set -u

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

pass=0
fail=0
warn=0

check() {
  local name="$1" cmd="$2" required="$3"
  if command -v "$cmd" >/dev/null 2>&1; then
    local version
    version=$($cmd --version 2>&1 | head -n1)
    echo -e "${GREEN}✔${NC} $name: $version"
    pass=$((pass+1))
  else
    if [ "$required" = "required" ]; then
      echo -e "${RED}✘${NC} $name: NOT FOUND (required)"
      fail=$((fail+1))
    else
      echo -e "${YELLOW}!${NC} $name: not found (optional)"
      warn=$((warn+1))
    fi
  fi
}

echo "Checking prerequisites for the ECS Mastery curriculum..."
echo

check "AWS CLI v2"  aws       required
check "Docker"      docker    required
check "Terraform"   terraform required
check "jq"          jq        required
check "curl"        curl      required
check "hey (load gen)"  hey   optional
check "k6 (load gen)"   k6    optional
check "Node.js (for CDK)" node optional

echo
echo "Checking AWS auth..."
if aws sts get-caller-identity >/dev/null 2>&1; then
  identity=$(aws sts get-caller-identity --query 'Arn' --output text)
  echo -e "${GREEN}✔${NC} AWS CLI authenticated as: $identity"
  pass=$((pass+1))
else
  echo -e "${RED}✘${NC} AWS CLI not authenticated. Run 'aws configure' or set up SSO."
  fail=$((fail+1))
fi

echo
echo "Summary: $pass passed, $warn optional missing, $fail required missing"
if [ "$fail" -gt 0 ]; then
  exit 1
fi
