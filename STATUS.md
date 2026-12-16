# STATUS

## Onde parei

Build do GitHub consertado para o upstream `dsh-v0.3.0-rc.2`:

- Causa: o agendamento passou a resolver `0.3.0-rc.2`, o upstream reorganizou os scripts de desktop e já
  absorveu o suporte Linux (target, `deepseek-harness`, sharp/Electron, Office nativo). O patch de 23
  arquivos da `0.2.2-rc.5` não aplicava e `build.sh` abortava em `checkout inconsistente`.
- Correção: patch regenerado contra `dsh-v0.3.0-rc.2`; restou só `apps/desktop/src/main.ts` (ícone da
  bandeja no Linux + `dsh://` via `second-instance`). O resto do port agora é upstream.
- `scripts/build.sh dsh-v0.3.0-rc.2` → `exit=0` em 23min (build completo, gates inclusos)
- `scripts/verify-appimage.sh dist/*.AppImage` → `cli: dump-config ok (1419 lines)` /
  `office: native LibreOfficeKit (linux-x64-glibc)` / `boot: window opened and Host is serving` / `exit=0`
- AppImage em `dist/`: 392 MiB (`410.741.687` bytes)
- Deep link: app aberto + segunda instância com `dsh://open` → segunda sai `0`, primeira continua viva,
  sem segundo `dsh web:` no log
- `scripts/check-patch.sh` → todos os checks `ok`
- Notas de release: `scripts/upstream-notes.sh` mantém só a seção em inglês do changelog
  upstream e remove o `@` das menções (evita notificar/creditar autores como contribuidores);
  `scripts/test-upstream-notes.sh` roda no preflight. Release `v0.3.0-rc.2` regravado com as
  notas limpas (`0` menções `@`, `0` linhas em chinês).

## Próximo passo

- Nenhum bloqueio: run `49877635759` verde (preflight, version, build e release) para `dsh-v0.3.0-rc.3`; corrigido `SC2002` em `scripts/test-upstream-notes.sh` (commit `005d02a`).
- Opcional: `desktopName`/`syncDesktopName` para o aviso de WM_CLASS do electron-builder (não bloqueia).

## Pendências conhecidas

- Auto-update oficial não existe no Linux: atualização = novo Release / `install.sh`.
- `desktop login shell: /usr/bin/bash failed (timeout)` em alguns boots.
- Cadeia de suprimentos endurecida: `install.sh` confere o `sha256` do asset contra o digest da API;
  build job com token read-only e `persist-credentials: false`; actions pinadas por SHA + dependabot;
  atestação de proveniência no release; `shellcheck` no preflight.
- O Host/CLI no Linux rodam em Electron Node mode com `app.asar` (comportamento upstream da 0.3.0);
  o patch antigo de Node standalone foi removido.
- Office: upstream fixa `@deepseek-ai/libreoffice-kit` 0.2.5, com engine `linux-x64-glibc`;
  `scripts/build.sh` não precisa mais fazer upgrade de dependência.
- `verify-appimage.sh` exige a linha `dsh web:` (Host realmente servindo) e roda sem `--no-sandbox`.
- Sandbox do Chromium: upstream desativa via `AppRun` só quando o probe `unshare -Ur` falha.
- Deep link `dsh://` registrado via `MimeType=x-scheme-handler/dsh` no `.desktop` e tratado no
  `second-instance` (Linux recebe a URL por argv, não por `open-url`). Verificado 15/12.
- Build completo local levou 23min; o job tem `timeout-minutes: 180`.
