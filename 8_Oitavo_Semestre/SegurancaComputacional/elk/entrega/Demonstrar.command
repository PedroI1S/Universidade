#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

echo "============================================================"
echo "     DEMONSTRACAO DO LAB ELK (ELASTICSEARCH + KIBANA)       "
echo "   VM1 Elasticsearch | VM2 Kibana | VM3 Apache+MySQL+Beats  "
echo "        Seguranca Computacional - 8o Semestre               "
echo "============================================================"
echo ""

if bash executar-mac.sh; then
  echo ""
  echo "------------------------------------------------------------"
  echo " Demonstracao concluida com APROVACAO TOTAL!"
  echo " Evidencias em ./evidencias/ (ultima-execucao.txt)."
  echo ""
  echo " Kibana:    http://localhost:5601"
  echo " Usuario:   elastic    Senha: ElasticLab2026"
  echo "------------------------------------------------------------"
  echo ""
  echo "Abrir a dashboard no navegador? [S/n]"
  read -r resposta || resposta="s"
  if [[ ! "$resposta" =~ ^[nN]$ ]]; then
    open "http://localhost:5601/app/dashboards#/view/lab-elk-visao-geral"
  fi
else
  echo ""
  echo "[-] A demonstracao encontrou erros. Confira as mensagens acima"
  echo "    e o arquivo evidencias/ultima-execucao.txt."
fi

echo ""
echo "Parar as 3 VMs agora para liberar a RAM? [s/N]"
read -r parar || parar="n"
if [[ "$parar" =~ ^[sS]$ ]]; then
  bash down.sh
fi
echo ""
read -r -p "Pressione Enter para encerrar."
