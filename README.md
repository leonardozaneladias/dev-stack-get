# dev-stack-get

Bootstrap publico do [dev-stack](https://github.com/leonardozaneladias/dev-stack)
(repo privado). Um comando leva do zero a pagina do instalador:

```bash
# macOS (Terminal) ou WSL2/Ubuntu:
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/leonardozaneladias/dev-stack-get/main/get.sh)"
```

```powershell
# Windows (PowerShell) - instala o WSL2/Ubuntu se faltar e continua la dentro:
irm https://raw.githubusercontent.com/leonardozaneladias/dev-stack-get/main/get.ps1 | iex
```

A fonte canonica destes scripts vive em `installer/` no repo dev-stack —
edicoes sao publicadas aqui por `installer/get-publish.sh`. Nao edite aqui.
