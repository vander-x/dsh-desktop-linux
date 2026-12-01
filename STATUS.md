# STATUS

## Onde parei

Ciclo completo fechado e verificado:

- `scripts/build.sh dsh-v0.2.2-rc.5` → `exit=0` (após reboot, `/tmp` limpo)
- `scripts/verify-appimage.sh dist/*.AppImage` → `cli: dump-config ok (1287 lines)` / `office: native LibreOfficeKit (linux-x64-glibc)` / `boot: window opened without error fatal` / `exit=0`
- AppImage em `dist/`: 411 MB (`430.040.289` bytes)
- Release publicado pelo CI (`v0.2.2-rc.5`, asset de 430 MB, digest `beeba970…`); hash local difere por não ser build bit-reprodutível
- App instalado: `~/.local/opt/dsh-desktop/dsh.AppImage`, launcher `~/.local/bin/dsh-desktop`, entrada `.desktop`, ícone 1024px
- Tray registrado no `StatusNotifierWatcher` do quickshell; janela `deepseek-ai-dsh-desktop`

## Causa das falhas intermitentes

`/tmp` é tmpfs de 5,3 GB e enchia durante empacotamento (`ETIMEDOUT`, `Host readiness exceeded 120s`, `write -122`). `build.sh` agora exporta `TMPDIR="$ROOT/.build/tmp"`.

## Próximo passo

- Tarefa real de modelo: precisa de `DEEPSEEK_API_KEY` em `~/.local/share/dsh/.env` ou sign-in na janela. Sem isso o runtime para em `MISSING_CREDENTIAL`.
- Opcional: `desktopName`/`syncDesktopName` para o aviso de WM_CLASS.

## Pendências conhecidas

- Auto-update oficial não existe no Linux: atualização = novo Release / `install.sh`.
- `desktop login shell: /usr/bin/bash failed (timeout)` em alguns boots.
- Patch com 23 arquivos; o upgrade do kit Office para 0.2.4 vive no `build.sh`, não no patch.
- Cadeia de suprimentos endurecida (30/11): `install.sh` confere o `sha256` do asset contra o digest da API; build job com token read-only e `persist-credentials: false`; actions pinadas por SHA + dependabot; atestação de proveniência no release; `shellcheck` no preflight.
- `verify-appimage.sh` passou a exigir a linha `dsh web:` (Host realmente servindo) e roda sem `--no-sandbox`.
- Sandbox do Chromium ativo sem flags: renderer com `Seccomp: 2` via user namespaces (verificado 28/11). `--no-sandbox` removido do launcher e do `install.sh`.
- Clique esquerdo na bandeja funciona no quickshell (abre a janela, 28/11); em hosts que não enviam `Activate`, o menu de contexto continua sendo a via.
- Deep link `dsh://` registrado via `MimeType=x-scheme-handler/dsh` no `.desktop` e tratado no `second-instance` (Linux recebe a URL por argv, não por `open-url`). Verificado 29/11: app fechado abre com `deepseek-harness dsh://open` no argv; app aberto não cria segunda instância e traz a janela para frente.
- `build.sh` falha se o engine Office nativo pedido (0.2.4) não estiver no pacote — evita publicar 358 MB com WASM por engano.
