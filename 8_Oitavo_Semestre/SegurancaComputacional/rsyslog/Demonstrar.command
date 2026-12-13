#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

echo "============================================================"
echo "    DEMONSTRACAO DO SERVIDOR DE LOGS (RSYSLOG / VM)        "
echo "        Seguranca Computacional - 8o Semestre              "
echo "============================================================"
echo ""

if bash executar-mac.sh; then
  echo ""
  echo "------------------------------------------------------------"
  echo " Demonstracao concluida com APROVACAO TOTAL!"
  echo " Todas as evidencias estao arquivadas em ./evidencias/."
  echo "------------------------------------------------------------"
  echo ""
  echo "Deseja abrir o monitoramento de logs em tempo real (tail -f)? [s/N]"
  read -r resposta || resposta="n"
  if [[ "$resposta" =~ ^[sS]$ ]]; then
    echo "Pressione Ctrl+C para encerrar o monitoramento a qualquer momento..."
    limactl shell atividade-logserver -- sudo tail -f /var/log/remotelogs/central.log
  fi
else
  echo ""
  echo "[-] A demonstracao encontrou erros. Confira as mensagens acima."
fi

echo ""
read -r -p "Pressione Enter para encerrar."
