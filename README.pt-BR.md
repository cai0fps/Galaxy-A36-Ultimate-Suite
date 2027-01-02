# Galaxy A36 Ultimate Suite (`z_a36_suite`)

[English](README.md) | **Português (Brasil)**

Módulo unificado para **KernelSU** (compatível com `magic_mount_rs`) voltado ao **Samsung Galaxy A36 (`SM-A366E` / `a36xq` · Snapdragon 6 Gen 3 `SM6475`)** rodando **One UI 9 (Android 17)**.

> [!NOTE]
> Todos os ajustes foram auditados diretamente no aparelho (XMLs, `SamsungCamera 17.0.00.82`, `dumpsys`, kernel `/sys` e contextos SELinux), sem flags mortas ou promessas incompatíveis com o hardware/HAL.

---

## Recursos incluídos (v2.1)

### 1. Camera Mod (`camera-feature.xml` + permissões Camera2)
- **Ultra-wide (`0.5×`) liberada em Vídeo `UHD 30` (4K)** via `seamless-zoom-support="true"` no perfil `3840X2160`.
- **Correção da Galeria na Câmera:** `SUPPORT_QUICK_VIEW_PLUS="false"` + `SUPPORT_QUICK_VIEW_SCALE_VI="true"` para abrir `ImageQuickViewActivity` diretamente ao tocar na miniatura.
- **Flags verificadas no `SamsungCamera 17.0.00.82`:** Camera Assistant completo (Adaptive Pixel, Auto Lens Switching, Crop Zoom 2x/10x, Distortion Correction, Focus Peaking, Focus Priority/Speed, Fast Shutter, Picture/Video Softening, Wide Flash Menu, Night Video), Histograma, High Bitrate Video, Multi-Mic / Bluetooth Mix Mic, Max Night Shot, Hyperlapse Night/UHD/VDIS/SuperSteady, Motion Photo 50 MP / Best Face / VDIS, Document Scan Object Removal, Horizon Lock, Single Take, transição de lente rápida (`100 ms`), fila de pós-processamento (`30` frames) e `SUPPORT_LOG_VIDEO="false"` (evita `err -22` no Vídeo Pro em sistemas com spoof de modelo).
- Permissões Camera2 em `/vendor/etc/permissions/` com contexto SELinux `u:object_r:vendor_configs_file:s0`.

### 2. One UI 9 Tweaks (`floating_feature.xml` System & Vendor)
- **Perfil de Desempenho Leve (`LOW_HEAT_MODE`)** e **Processamento aprimorado (`ENHANCED_CPU_RESPONSIVENESS`)**.
- **Saúde e ciclos da bateria (`BSOH_SETTINGS`)**, carregamento rápido **PD HV**, **Night Dim**, **Brilho Extra**, **Brilho de Vídeo (HDR Effect)**, **VoIP Sound Louder**, **AOD Fullscreen + animação de brilho**, **Desktop Windowing** e **Story Editor**.
- 100% compatível com o módulo `a36_to_flagship` (preserva todas as flags de IA/Flagship).

### 3. Otimização de Rede, Memória e Armazenamento (`apply_temp.sh`)
- **Rede:** TCP Congestion Control alterado para **`bbr`**.
- **Memória / VM:** `vm.swappiness=80`, `vm.vfs_cache_pressure=80` e troca segura de ZRAM para **`lz4`** (só executa quando o uso da ZRAM é baixo, evitando OOM).
- **Armazenamento UFS:** `read_ahead_kb` reduzido de `512` para **`128 KB`** nos blocos `sd*` e `dm-*`.
- **Confiabilidade no boot e compatibilidade com `a36_to_flagship`:** `post-fs-data.sh` sincroniza o `floating_feature.xml` unificado antes do `magic_mount_rs` montar (com backup em `.flagship_ff.bak`), enquanto `boot-completed.sh` roda em background após `SystemUI` + `20s`, grava `/data/local/tmp/z_a36_suite.log` e reforça `vm.swappiness=80` após o `sdhms`.
- **Verificação real no `zygote64`:** a WebUI checa `/proc/<PID>/mountinfo` do `zygote64` (`ZYG_CAM`, `ZYG_FF`), o estado de `kernel_umount` e inclui o botão **Ver Log de Boot**.
- **Mounts seguros para `magic_mount_rs`:** nunca desmonta para arquivo dummy de `0 bytes`, valida tamanhos e contextos SELinux (`system_file` / `vendor_configs_file` / `restorecon` MCS nas preferências da Câmera).

### 4. AdBlock Hosts (StevenBlack Unified)
- Lista unificada com **85k+ domínios bloqueados** em `/system/etc/hosts`.
- **Pausável com segurança:** alterna via bind-mount para `hosts_clean` (`127.0.0.1 localhost`) sem expor arquivo vazio.
- **Atualizável direto pela WebUI** via `/system/bin/curl` com validação de integridade antes de substituir.

### 5. WebUI v2.0 Dinâmica (`webroot/index.html` + `webui_api.sh`)
Interface AMOLED nativa para o KernelSU Manager com 4 abas (sem botão Action extra no KernelSU Manager para evitar cliques acidentais):
- **Painel:** anel animado de carga/potência, gráfico SVG ao vivo (Potência & Temperatura), ciclos reais da bateria, proteção da bateria (Desativada / Básica / Máxima), clocks CPU (Little/Big), barras de RAM/ZRAM e chips do kernel (`TCP`, `SWP`, `I/O`, `ZRAM`).
- **Áudio:** diagnóstico em tempo real de fone Bluetooth A2DP/BLE/USB-C (codec ativo, kHz, bits, DSP Offload e lista real de codecs suportados pelo chip do fone), além de switches para **Tube Amp Pro** e **Upscaler UHQ (USB-C)**.
- **Módulos:** status dos 4 mounts, switch **AdBlock ON/Pausado**, botão **Atualizar Lista de Hosts** e **Reparar & Reaplicar Tudo**.
- **Ajustes:** switches táteis para **Perfil Leve**, **120 Hz / 60 Hz**, **Extra Dim**, **Animações (0.5x / 0.75x / 1.0x)**, **ADB Wi-Fi (`5555`)**, **Limpar LOG Câmera** e **Compilar ART (`speed-profile`)**.

---

## Instalação
1. Baixe `A36_Ultimate_Suite.zip` em [Releases](https://github.com/cai0fps/Galaxy-A36-Ultimate-Suite/releases) (ou gere via `build.ps1`).
2. Instale pelo **KernelSU Manager → Módulos → Instalar**.
3. Reinicie o aparelho (ou use **Soft-Reboot** do próprio KernelSU).
4. Abra **KernelSU Manager → Módulos → Galaxy A36 Ultimate Suite → WebUI**.

---

## Como empacotar o ZIP (Windows / PowerShell)
```powershell
.\build.ps1
```
O script normaliza todas as quebras de linha para `LF`, garante caminhos POSIX (`/`) dentro do ZIP e gera `dist\A36_Ultimate_Suite.zip` excluindo arquivos exclusivos do repositório.

---

## Limitações conhecidas de hardware / HAL (`SM-A366E`)
- **Câmera HAL (`camera.qcom.so`):** os sensores físicos reportam nível `LIMITED` sem `RAW_SENSOR` nativo nem `cameraId=20` (por isso *Gravação Dupla* no modo Vídeo, *LOG 10-bit* e *HDR10+ 10-bit* não são ativados; para fotos `.dng`, use apps de terceiros como o ProShot).
- **Bluetooth HD (`LDAC` / `aptX` / `SSC`):** o aparelho possui suporte completo no sistema; os codecs exibidos dependem do suporte físico do fone conectado.

---

## Licença
Distribuído sob a licença [MIT](LICENSE).
