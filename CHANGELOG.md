# Changelog — Galaxy A36 Ultimate Suite

## v2.2
- Adicionado `updateJson` nativo do KernelSU para verificação automática de atualizações pelo GitHub.
- Botão **Verificar Atualização** na aba **Módulos** da WebUI.
- Descrição do `module.prop` limpa e objetiva.

## v2.1
- Correção de prioridade com `a36_to_flagship` via `post-fs-data.sh` (com backup `.flagship_ff.bak`).
- `boot-completed.sh` assíncrono com log em `/data/local/tmp/z_a36_suite.log` e reforço pós-`sdhms` de `vm.swappiness=80`.
- Reativação de `SUPPORT_FLASH_IN_WIDE_LENS="true"` (mantendo `0.5×` em `UHD 30` e correção da Galeria).
- Atualização da lista de hosts (`StevenBlack`) e verificação real de `mountinfo` do `zygote64` na WebUI.

## v2.0
- WebUI AMOLED dinâmica com 4 abas (*Painel*, *Áudio*, *Módulos*, *Ajustes*), gráficos SVG ao vivo, diagnóstico Bluetooth A2DP/BLE/USB-C e atualizador de hosts.
- Rede/Memória/I/O: TCP `bbr`, `swappiness=80`, `vfs_cache_pressure=80`, `read_ahead_kb=128` e troca segura de ZRAM para `lz4`.
