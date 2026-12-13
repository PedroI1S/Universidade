# Desafio: instalar e demonstrar pfSense

**Estado verificado em 13 de outubro de 2026:** pfSense **2.9.0-RELEASE amd64** instalado e iniciado pelo disco virtual na VM `Atividade pfSense`. O console exibiu **“Bootup complete”**. WAN `em0`: `192.168.64.2/24` por DHCP. LAN `em1`: corrigida de `192.168.1.1/24` para `192.168.50.1/24`; servidor DHCP LAN desativado e HTTPS mantido. O usuário tratou o aviso do certificado local no Safari. Login e **Status → Dashboard** foram verificados em `https://127.0.0.1:18443`; as duas interfaces estavam ativas e a versão instalada foi confirmada. Por escolha expressa do usuário, a senha padrão foi mantida e o Dashboard foi deixado aberto para a apresentação. O laboratório Docker cobre iptables e Squid. pfSense é um sistema separado, baseado em FreeBSD.

## VM preparada nesta execução

UTM 4.7.5; emulação x86_64 com CPU **qemu64**; 2 GB de RAM; disco virtual de 16 GB. A CPU padrão apresentou erro de boot no ZFS; a troca para qemu64 permitiu iniciar o instalador. ISO fornecido: `netgate-installer-v1.2-RELEASE-amd64.iso.gz`. SHA-256 conferido com a Netgate: `184514fe7df0d339362c1e33fa051c464577a450528759b343ade894c7c57955`.

WAN: placa e1000 na Shared Network do UTM, MAC `9E:A2:2F:4F:67:2B`. LAN: segunda e1000, MAC `52:54:00:12:50:01`, adicionada pelos argumentos QEMU abaixo:

```text
-netdev
user,id=lablan,net=192.168.50.0/24,restrict=on,hostfwd=tcp:127.0.0.1:18443-192.168.50.1:443
-device
e1000,netdev=lablan,mac=52:54:00:12:50:01
```

Para esta VM, configure a LAN do pfSense como `192.168.50.1/24`. O encaminhamento já preparado permitirá abrir o painel no Mac em `https://127.0.0.1:18443`, após instalar e habilitar o painel na LAN. Ele publica somente a porta de administração no localhost do Mac. Esta LAN emulada não conecta automaticamente outra VM cliente; para testar roteamento de um cliente completo, use a alternativa Host Only descrita a seguir. [Encaminhamento de portas do QEMU](https://www.qemu.org/docs/master/system/devices/net.html).

A VM e a cópia local do ISO ficam no armazenamento do próprio UTM, fora do iCloud. O arquivo original em Downloads foi preservado. Para iniciar ou retomar, abra o UTM e selecione `Atividade pfSense`. O instalador reconheceu as interfaces `em0` (WAN) e `em1` (LAN).

### Retomar nesta VM

Clique dentro do console para usar o teclado. Para soltar o teclado e o mouse, pressione Command + Option. Use setas, Tab e Enter nos menus; aguarde cada mudança de tela, pois a emulação é lenta.

1. A VM já está ligada e o primeiro boot foi verificado. Para iniciar novamente quando estiver parada, use **Start** no UTM.
2. Abra `https://127.0.0.1:18443` em seu navegador. O aviso do certificado local precisa ser tratado diretamente pelo usuário, após conferir que o endereço é o desta VM local.
3. Login e Dashboard já foram verificados. O usuário decidiu manter a senha padrão neste laboratório; não há troca de senha pendente.
4. Para apresentações futuras, confirme no console WAN `em0` por DHCP e LAN `em1` em `192.168.50.1/24`.

Se for repetir a instalação e o ISO estiver bloqueado ao ejetar: escolha **Halt** na tela **Complete**, aguarde **“All buffers synced”** e **“The operating system has halted”**, pare a VM no UTM e retire a mídia enquanto ela estiver parada. O erro de CD bloqueado não significa falha da instalação. O usuário ejetou o ISO nesta execução e o sistema iniciou pelo disco instalado.

A instalação, o primeiro boot, o login e o Dashboard foram verificados. Hostname permanece `pfSense.home.arpa` e fuso `Etc/UTC`; alterações tentadas no assistente não foram aplicadas. O Dashboard mostrou **“Unable to check for updates”**, portanto não foi confirmado acesso aos servidores de atualização. A senha padrão foi mantida por escolha do usuário. O tráfego de um cliente através do pfSense não foi testado; é uma demonstração adicional, além da instalação pedida no desafio. O vídeo da atividade principal ainda precisa ser gravado.

## Preparação no seu Mac Apple Silicon

Para computadores de terceiros, o pfSense exige CPU **amd64/x86-64**. No seu Mac ARM, use emulação x86-64, ou execute a VM em um computador Intel/AMD do laboratório. Para esta atividade, reserve 2 GB de RAM, disco virtual de 16 GB e duas placas de rede. [Requisitos oficiais](https://docs.netgate.com/pfsense/en/latest/hardware/minimum-requirements.html).

1. Instale o UTM pela versão gratuita oficial. [Instalação do UTM](https://docs.getutm.app/installation/macos/).
2. Baixe o **Netgate Installer AMD64 ISO** usando sua conta da Netgate Store. O instalador é gratuito e a obtenção passa pelo processo da loja. Compare o SHA-256 informado pela Netgate antes de descompactar o arquivo. A imagem ARM é destinada a aparelhos Netgate; não serve como imagem genérica para este Mac. [Download e verificação oficiais](https://docs.netgate.com/pfsense/en/latest/install/download-installer-image.html).
3. No UTM, crie uma VM com **Emulate**, arquitetura **x86_64**, ISO como mídia de boot, 2 GB de RAM e disco novo de 16 GB. A emulação pode ser lenta.
4. Configure duas placas virtuais e anote os MACs. WAN: rede compartilhada/NAT com Internet. LAN: rede **Host Only** dedicada. Se adicionar uma VM cliente, selecione a mesma Host Network nas duas VMs; redes isoladas diferentes não se comunicam. [Modos de rede do UTM](https://docs.getutm.app/settings-qemu/devices/network/network/).

## Instalação

Inicie pelo ISO, siga os termos e selecione Install. Associe a placa com Internet à WAN e configure DHCP. Escolha pfSense CE quando oferecido pelo instalador, selecione o disco virtual novo e prossiga. O instalador atual precisa de Internet para baixar os pacotes. Reinicie sem o ISO. Identifique as interfaces pelo MAC; os nomes dependem da placa emulada. [Passos do instalador](https://docs.netgate.com/pfsense/en/latest/install/install-walkthrough.html).

No console, confirme WAN e LAN. Configure a LAN como `192.168.50.1/24`, desde que essa rede não coincida com a WAN ou outra rede do Mac. Use DHCP LAN ou atribua `192.168.50.10/24` ao cliente, gateway e DNS `192.168.50.1`. Se a rede Host Only tiver outro servidor DHCP, evite dois servidores DHCP ativos na mesma rede.

Do cliente LAN, abra `https://192.168.50.1`. Confira o endereço mostrado no console. Se aparecer o aviso de certificado local, confirme que é a sua VM. Complete o assistente: hostname, fuso `America/Sao_Paulo`, WAN DHCP e LAN escolhida; altere a senha administrativa. Em WAN atrás de NAT privado, ajuste “Block private networks” para esse laboratório. [Assistente oficial](https://docs.netgate.com/pfsense/en/latest/config/setup-wizard.html).

## Demonstrar funcionamento

O desafio pede instalação. Mostre o console e o Dashboard com interfaces e versão para evidenciar o sistema instalado. Como demonstração adicional opcional, um cliente LAN pode acessar a Internet através do pfSense.

Como teste adicional de filtragem:

1. No cliente LAN, execute `ping -c 3 1.1.1.1` e confirme que funciona antes da regra.
2. Em **Firewall → Rules → LAN**, crie uma regra **Block**, IPv4, protocolo **ICMP**, origem **LAN net**, destino `1.1.1.1`, com registro habilitado. Coloque-a acima da permissão geral LAN e aplique.
3. Inicie um novo ping. Se houver estado anterior que mantenha a permissão, remova apenas o estado dessa comunicação em **Diagnostics → States** e repita.
4. Mostre o bloqueio e o registro em **Status → System Logs → Firewall**. Desative a regra, aplique e confirme que um novo ping volta a funcionar.

As regras de interface são avaliadas na entrada e a ordem importa. [Metodologia de regras](https://docs.netgate.com/pfsense/en/latest/firewall/rule-methodology.html).

Para incluir o desafio no vídeo, grave o console e o Dashboard com Shift + Command + 5. A atividade principal exige a demonstração real do Squid antes e depois do bloqueio; este roteiro não substitui o vídeo.
