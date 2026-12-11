#!/usr/bin/env bash
# Script de teste de conectividade para rodar no terminal do SageMaker Studio (VpcOnly)
# Valida serviços AWS (via TGW ou VPC endpoints) e serviços externos (via TGW).
# Uso: bash test-studio-endpoints.sh [region] [bucket] [account_id]

set -u

REGION="${1:-us-east-1}"
BUCKET="${2:-carboncloud-np-use1-ml}"
ACCOUNT_ID="${3:-420021022124}"
TIMEOUT=5

PASS=0
FAIL=0

check_https() {
  local label="$1"
  local host="$2"
  local code
  code=$(curl -sS -o /dev/null -w "%{http_code}" --connect-timeout "$TIMEOUT" --max-time "$TIMEOUT" "https://${host}" 2>/dev/null || echo "000")
  if [[ "$code" != "000" ]]; then
    printf "  [PASS] %-24s https://%s (HTTP %s)\n" "$label" "$host" "$code"
    PASS=$((PASS + 1))
  else
    printf "  [FAIL] %-24s https://%s (sem resposta/timeout)\n" "$label" "$host"
    FAIL=$((FAIL + 1))
  fi
}

check_cmd() {
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf "  [PASS] %-24s %s\n" "$label" "$*"
    PASS=$((PASS + 1))
  else
    printf "  [FAIL] %-24s %s\n" "$label" "$*"
    FAIL=$((FAIL + 1))
  fi
}

echo "============================================================"
echo " Teste de conectividade - SageMaker Studio (VpcOnly)"
echo " Region: ${REGION} | Account: ${ACCOUNT_ID} | Bucket: ${BUCKET}"
echo "============================================================"

echo ""
echo "1) HTTPS / DNS - Endpoints AWS"
check_https "sagemaker.api"     "api.sagemaker.${REGION}.amazonaws.com"
check_https "sagemaker.runtime" "runtime.sagemaker.${REGION}.amazonaws.com"
check_https "sagemaker.studio"  "studio.${REGION}.sagemaker.aws"
check_https "sts"               "sts.${REGION}.amazonaws.com"
check_https "logs"              "logs.${REGION}.amazonaws.com"
check_https "ecr.api"           "api.ecr.${REGION}.amazonaws.com"
check_https "ecr.dkr"           "${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
check_https "s3"                "s3.${REGION}.amazonaws.com"
check_https "ssm"               "ssm.${REGION}.amazonaws.com"

echo ""
echo "2) HTTPS / DNS - Servicos externos (saida via TGW)"
check_https "github"            "github.com"
check_https "pypi"              "pypi.org"
check_https "bigquery"          "bigquery.googleapis.com"
check_https "earth-engine"      "earthengine.googleapis.com"

echo ""
echo "3) Chamadas reais AWS CLI (validam rede + IAM da role do Studio)"
if command -v aws >/dev/null 2>&1; then
  check_cmd "sts identity"      aws sts get-caller-identity --region "$REGION"
  check_cmd "s3 list bucket"    aws s3 ls "s3://${BUCKET}/" --region "$REGION"
  check_cmd "sagemaker api"     aws sagemaker list-domains --region "$REGION"
  check_cmd "ecr api"           aws ecr describe-repositories --max-results 1 --region "$REGION"
  check_cmd "logs api"          aws logs describe-log-groups --limit 1 --region "$REGION"
else
  echo "  [WARN] aws CLI nao encontrado no ambiente; pulando etapa 3."
fi

echo ""
echo "============================================================"
echo " Resumo: ${PASS} PASS | ${FAIL} FAIL"
echo "============================================================"

if [[ "$FAIL" -gt 0 ]]; then
  exit 1
fi
