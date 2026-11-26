# win-xp-kvm

Windows XP Professional SP3 (pt-BR) em QEMU/KVM, aberto numa janela no seu display `:0`.
Um único comando: `./run.sh`.

## Uso

```bash
./run.sh              # 1ª vez: instala sozinho (~15-25 min). Depois: só boota.
./run.sh --reinstall  # apaga o disco e reinstala do zero (VM precisa estar fechada)
./run.sh --status     # tamanho do disco, instalado ou pendente, VM rodando ou não
./run.sh --shot a.ppm # screenshot da VM em execução (via QMP)
```

Rode no terminal do `:0`: o QEMU fica em primeiro plano nele; fechar a janela (ou Ctrl+C) encerra a VM.
Mouse: `usb-tablet` (sem captura, entra e sai da janela livremente). Se o teclado/mouse ficar preso: `Ctrl+Alt+G`.

## Onde fica cada coisa

| Caminho | O quê |
|---|---|
| `run.sh` | entrada única: cria o disco, instala (se vazio), inicia a VM |
| `config.env` | RAM, CPU, disco, ISO, chave, usuário. Sobrescreva em `config.local.env` (opcional) |
| `lib/common.sh` | funções: log, checagem/instalação de dependências, geração do `winnt.sif` |
| `unattend/winnt.sif.tpl` | resposta da instalação automática (sistema pt-BR, fuso Brasília, teclado US, NTFS) + instala Firefox e spice-guest-tools |
| `scripts/qmp.py` | cliente QMP: `sendkeys` (boot do CD), `key`, `type`, `screendump`, `cmd` |
| `scripts/fetch-payload.sh` | baixa Firefox 52.9 ESR e spice-guest-tools 0.74 para `/mnt/ssd1t/win-xp-kvm/payload/` |
| `/mnt/ssd1t/win-xp-kvm/winxp.qcow2` | disco da VM (qcow2 esparso, 20G virtuais) |
| `/mnt/ssd1t/win-xp-kvm/` | também `qmp.sock`, `floppy/winnt.sif` renderizado, `run.log` |

## Como funciona

- **Instalação limpa automática:** o `run.sh` monta a ISO como CD e um disquete virtual (FAT, gerado pelo QEMU a partir de
  `floppy/`) contendo `winnt.sif`. O setup do XP lê esse arquivo e não faz perguntas (EULA, chave, partição, região, rede).
- **Boot do CD:** o disco vazio cai no CD, que pede "Press any key"; o `qmp.py` aperta espaço nos primeiros ~14 s.
- **Detecção do estado sem marcador:** disco com menos de 1 GiB usado = instalação pendente (anexa CD + disquete).
  Depois da cópia de arquivos o CD já não é necessário, então fechar a janela no meio da instalação e rodar `./run.sh` de novo continua.
- **Hardware escolhido para o XP (sem drivers extras):** disco IDE, placa de rede RTL8139, VGA padrão, áudio AC97,
  tablet USB, relógio em horário local. Tudo é suportado pelo CD do XP.
- **Chave:** a do `config.env` é a divulgada publicamente na página da ISO
  (<https://archive.org/details/WinXPProSP3PortugueseBrazilian>).

## Firefox, resolução adaptativa e teclado

- **Teclado:** layout US (`InputLocale=0409:00000409` no template).
- **Payload:** `./scripts/fetch-payload.sh` (uma vez) baixa os instaladores. O `run.sh` anexa a pasta como disco FAT somente leitura
  (uma unidade extra no XP). No primeiro login o `[GuiRunOnce]` instala o Firefox 52.9 ESR (último que roda no XP) e o
  spice-guest-tools 0.74 em silêncio e reinicia uma vez.
- **Resolução adaptativa:** vídeo QXL + SPICE + `remote-viewer` (pacote `virt-viewer`). O agente do guest-tools muda a
  resolução do XP conforme o tamanho da janela (F11 = tela cheia). Sem `remote-viewer`, o `run.sh` cai para a janela GTK
  com VGA padrão (resolução fixa, imagem só escala).

## Dependências

`qemu-system-x86_64`, `qemu-img`, `python3` (já presentes); `virt-viewer` para a resolução adaptativa. Se faltarem, `run.sh` tenta instalar via `sudo` (pacman/apt/dnf).
Usa `/dev/kvm` quando acessível; sem ele cai para TCG (bem mais lento).

## Pegadinhas

- Windows XP é antigo e sem patches de segurança: a rede é NAT do QEMU (`-nic user`), sem acesso de entrada. Evite navegar por aí.
- Os avisos `pulseaudio: set_sink_input_volume() failed` do QEMU no terminal são inofensivos.
- Mais de 2 vCPUs não funciona no XP Pro; `SMP` em `config.env` fica em 1 ou 2.
