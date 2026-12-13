#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if bash executar-mac.sh; then
  echo 'Demonstracao concluida. Consulte README.md e a pasta evidencias/.'
else
  echo 'A demonstracao falhou. Confira a mensagem acima.'
fi
read -r -p 'Pressione Enter para fechar.'
