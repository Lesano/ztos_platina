# ztOS no Xiaomi Mi 8 Lite (platina)

[English](README.md) | **Português**

Ficheiros do dispositivo e scripts para correr o [ztOS](https://github.com/Zerone-Laboratories/ztOS) (a interface ztMETRO sobre Arch Linux ARM) no Xiaomi Mi 8 Lite (`xiaomi-platina`, Snapdragon 660). O kernel, o firmware e o initramfs vêm do port de postmarketOS em [pmos_platina](https://github.com/Lesano/pmos_platina).

> Projeto não oficial, em desenvolvimento e testado num único telemóvel. A instalação **apaga os dados do telemóvel**. Não há imagens para descarregar: teriam firmware proprietário, por isso são compiladas com o firmware do teu próprio telemóvel.

## Estado

Testado no telemóvel em dezembro de 2026, com o ztOS 0.2.3-BETA-1.3 e o kernel 7.2.15:

| Função | Estado |
|---|---|
| Arranque, ecrã e toque | ✅ |
| Wi-Fi | ✅ |
| Som | ✅ |
| Bateria e percentagem | ✅ |
| Brilho | ✅ |
| Vibração | ✅ |
| Bluetooth | 🟡 Liga, emparelhamento por testar |
| Sensores | 🟡 Por testar |
| Chamadas, SMS e dados móveis | 🟡 Por testar |
| Câmaras | ❌ |
| Waydroid | ❌ |
| Suspensão | ❌ Desligada de propósito |

Limites conhecidos:
- **Waydroid** não funciona: o kernel não tem Binder. O ztOS também tem o ATL para aplicações Android, por testar aqui.
- **Câmara de trás**: funciona de forma experimental no pmos_platina, mas o patch do libcamera não está incluído aqui.
- O `rmtfs` só lê as partições do modem (`-r`), para proteger o IMEI e a calibração. Mantém-no assim.

## Compilar

É preciso o bootloader desbloqueado e o Ubuntu 22.04 (o WSL serve).

1. Compila o postmarketOS com o [pmos_platina](https://github.com/Lesano/pmos_platina) (`scripts/get-firmware.sh` e depois `scripts/build.sh`). Os ficheiros são lidos de `~/platinapmos` (muda-se com `PMOS_DIR`).
2. Instala as ferramentas. É o único passo que usa sudo; repete-o se o WSL reiniciar:

   ```
   scripts/setup-host.sh
   ```
3. Compila o ztOS. Pergunta o utilizador e a palavra-passe do telemóvel:

   ```
   scripts/build.sh
   ```

A primeira compilação demorou cerca de hora e meia num portátil com 8 núcleos, porque os programas ARM correm num emulador. O sistema ztOS fica guardado, e as seguintes só repetem a parte do telemóvel. O `scripts/status.sh`, noutro terminal, mostra o progresso.

As imagens ficam em `out/`. **Não as publiques.**

## Instalar

**Isto apaga o postmarketOS ou o Android e todos os dados.** Com o telemóvel em fastboot:

```
fastboot flash userdata ztos-platina-root.img
fastboot boot ztos-platina-boot.img
```

A partição `boot` não é alterada, por isso o telemóvel precisa do segundo comando em cada arranque. Por USB: `ssh <utilizador>@172.16.42.1`.

## Conteúdo

- `device/xiaomi-platina/`: manifesto ztOSIAL e ficheiros próprios do telemóvel
- `scripts/build.sh`: compila tudo, ou só `boot` ou `gsi`
- `scripts/get-sources.sh`: descarrega o ztOS e os serviços Qualcomm nos commits testados
- `scripts/gsi.py`: corre o construtor do ztOS no Ubuntu 22.04 sem alterar o código dele
- `scripts/nsrun.py`: root dentro de um user namespace, para a compilação não precisar de sudo
- `scripts/assemble.sh`: junta o sistema, os módulos do kernel, o firmware e os serviços Qualcomm
- `scripts/patch-ztmetro.py`: vibração, e os nomes do hardware nas Definições
- `scripts/mkboot.py`: a imagem de arranque. Recusa um initramfs de outra compilação do kernel

## Créditos

- [Zerone-Laboratories](https://github.com/Zerone-Laboratories/ztOS): ztOS
- [aLpHa-Git-69/ztos-xiaomi-lavender](https://github.com/aLpHa-Git-69/ztos-xiaomi-lavender): o port do Redmi Note 7, que este segue
- [postmarketOS](https://postmarketos.org) e [sdm660-mainline](https://github.com/sdm660-mainline/linux): initramfs, carregador de firmware e kernel
- [linux-msm](https://github.com/linux-msm): qrtr, rmtfs, tqftpserv, pd-mapper e diag
