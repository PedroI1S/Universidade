# SegurancaComputacional

Total de arquivos de programacao neste ramo: 74

## Subpastas

- AES: 2 arquivo(s) de programacao
- DES: 2 arquivo(s) de programacao
- assinatura_dsa: 3 arquivo(s) de programacao
- crypto_rsa_ec: 5 arquivo(s) de programacao
- elk: 23 arquivo(s) de programacao
- evidencias: 0 arquivo(s) de programacao (saidas do laboratorio de rsyslog)
- firewall: 4 arquivo(s) de programacao
- hash_auth: 1 arquivo(s) de programacao
- rsyslog: 5 arquivo(s) de programacao
- seminario_mitre: 1 arquivo(s) de programacao
- snort: 4 arquivo(s) de programacao
- sql_injection: 24 arquivo(s) de programacao
- temp: 0 arquivo(s) de programacao (documentacao e roteiro do laboratorio de rsyslog)

As chaves privadas geradas nas atividades e os videos de demonstracao nao foram incluidos. As senhas presentes nos scripts sao apenas dos laboratorios locais.

## O que cada codigo faz

- AES/cripto_AES.py: esteganografia em PDF com AES em varios modos de operacao.
- AES/demo_modos_AES.py: demonstracao didatica dos modos do AES.
- DES/DES/cripto_DES.py: mensagem escondida em PDF com DES.
- DES/Matriz/cripto.py: cifra didatica baseada em oito matrizes.
- assinatura_dsa/emissor.py: gera chaves DSA, assina, cifra e envia a mensagem por email.
- assinatura_dsa/verificador.py: decifra e verifica a assinatura recebida.
- assinatura_dsa/preparar_demo.py: prepara os arquivos da demonstracao.
- crypto_rsa_ec/01_ssh-keygen.sh, 02_openssl.sh e 03_gen_keys.py: geram pares de chaves RSA e EC de tres formas.
- crypto_rsa_ec/04_rsa_encrypt_decrypt.py: cifra e decifra com RSA-OAEP.
- crypto_rsa_ec/05_ec_encrypt_decrypt.py: cifra e decifra com curvas elipticas (ECIES).
- elk: scripts que criam tres VMs (Elasticsearch, Kibana e web com Beats), montam a dashboard e testam o laboratorio; entrega/ contem a versao entregue.
- firewall/PedroMariano-Firewall: regras de iptables, proxy Squid e testes em Docker.
- hash_auth/autenticacao_hash.py: seis esquemas de autenticacao de mensagens com funcao hash.
- rsyslog: instalacao, encaminhadores de log e testes do servidor central de logs.
- seminario_mitre/apresentacao_mitre_attack.html: slides do seminario sobre MITRE ATT&CK.
- snort: instalacao, regras, geracao de trafego e testes do IDS Snort.
- sql_injection: testes de SQL Injection e exploits em VMs vulneraveis locais (Metasploitable 2 e DVWA); entrega/ contem a versao entregue.
