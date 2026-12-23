# LEGO Star Wars: The Video Game - Native Port Build Guide

**GameID:** GL5E4F (USA)  
**Target:** RK3326 (R36S, RG35XX, etc.)  
**Stack:** gc-recomp (PPC→AArch64) + Starlet (GX→OpenGL ES 3.1)  
**Repo:** https://github.com/caickroberto4-lang/lswrg

---

## 📁 Estrutura do Port

```
legostarwarsthevideogame/
├── .github/workflows/build-port.yml   # GitHub Actions workflow
├── build.sh                           # Script de build local (Linux/WSL)
├── GL5E4F.symbols.txt                 # Symbol map (17K linhas, lsw1-decomp)
├── GL5E4F.cfg                         # HLE config (13 funções)
├── portverse.cfg                      # Config runtime (FPS=24, BOOT=0)
├── LEGO Star Wars The Video Game.sh   # Launcher PortMaster
├── port.json                          # Metadados PortMaster
├── gameinfo.xml                       # Gamelist XML
├── README.md                          # Documentação
├── VERSION                            # Versão do port
├── gamefiles/
│   └── LEGO Star Wars - The Video Game (USA).rvz  (587 MB - NÃO versionado)
├── saves/                             # Memory cards (Dolphin GCI)
├── cache/                             # Cache de tradução
└── build/                             # Diretório de build (gitignored)
    ├── gc-recomp/
    ├── gc-recomp-build/
    └── starlet/
```

---

## 🎯 Funções HLE Configuradas (GL5E4F.cfg)

| Prioridade | Função | Endereço | Descrição |
|------------|--------|----------|-----------|
| CRITICAL | OSSaveContext | 0x8015DFB4 | Save PPC register context (fiber yield) |
| CRITICAL | OSLoadContext | 0x8015E034 | Restore PPC register context |
| HIGH | OSDisableInterrupts | 0x80160130 | Disable interrupts |
| HIGH | OSEnableInterrupts | 0x80160144 | Enable interrupts |
| HIGH | OSRestoreInterrupts | 0x80160158 | Restore interrupt state |
| HIGH | __OSDispatchInterrupt | 0x80160608 | Interrupt dispatch handler |
| HIGH | OSYieldThread | 0x80162A6C | Yield current thread |
| HIGH | OSCreateThread | 0x80162AA8 | Create new thread |
| HIGH | OSExitThread | 0x80162C90 | Exit current thread |
| HIGH | OSResumeThread | 0x80163070 | Resume suspended thread |
| HIGH | OSSuspendThread | 0x801632F8 | Suspend thread |
| HIGH | OSSleepThread | 0x80163468 | Sleep current thread |
| HIGH | OSWakeupThread | 0x80163554 | Wake up sleeping thread |

---

## ⚙️ Configuração Runtime (portverse.cfg)

```ini
FPS=24                    # Frames desenhados/seg (lógica fica 60Hz)
RENDER_DIVISOR=2          # 2 = meia resolução 3D (mais rápido)
SATURACAO=1.3             # Saturação de cor
CONTRASTE=1.1             # Contraste
IDIOMA=pt                 # pt = português (precisa traducao.pvt), en = inglês
BOOT=0                    # 0 = sem boot animation, 1 = com
```

### Tuning RK3326
| Perfil | FPS | RENDER_DIVISOR | Uso |
|--------|-----|----------------|-----|
| **Balanced (padrão)** | 24 | 2 | Recomendado |
| Qualidade | 20 | 1 | Mais bonito, mais lento |
| Performance | 30 | 3 | Máximo FPS, qualidade baixa |

---

## 🛠️ Método 1: GitHub Actions (Recomendado - Sem Instalar Nada)

### Pré-requisitos
- Conta GitHub
- Repo: https://github.com/caickroberto4-lang/lswrg

### Passos

#### 1. Criar Release com o Disco
```bash
# No GitHub Web UI:
# Releases → Create a new release
# Tag: game-disc-v1
# Título: Game Disc - LEGO Star Wars
# Anexe: LEGO Star Wars - The Video Game (USA).rvz (587 MB)
# Publish release
```

#### 2. Rodar Workflow
```bash
# Actions → Build LEGO Star Wars Native Port → Run workflow
# Branch: main
# release_tag: game-disc-v1
# Run workflow
```

#### 3. Aguardar Build (~10-15 min)
- Logs em tempo real na aba Actions
- Sucesso → Artifacts → `legostarwarsthevideogame-aarch64.zip`

#### 4. Baixar e Instalar no R36S
```bash
# No R36S (via SSH ou cartão SD):
unzip legostarwarsthevideogame-aarch64.zip
cp legostarwarsthevideogame.aarch64 /roms/ports/legostarwarsthevideogame/
chmod +x /roms/ports/legostarwarsthevideogame/legostarwarsthevideogame.aarch64
```

---

## 🐧 Método 2: WSL / Linux Local (Tem o .rvz Local)

### Pré-requisitos (Ubuntu 22.04+/Debian 12+)
```bash
sudo apt update && sudo apt install -y \
  git cmake g++ meson ninja-build \
  dolphin-emu \
  wget ca-certificates
```

### Build
```bash
cd /caminho/para/legostarwarsthevideogame
chmod +x build.sh
./build.sh
# Ou pular deps se já buildou antes:
./build.sh --skip-deps
```

### O que o script faz:
1. Clona gc-recomp + Starlet
2. Build gc-recomp (CMake) → `build/gc-recomp-build/gekko-recomp`
3. Build Starlet (Meson) → `build/starlet/build/libstarlet.so`
4. Extrai `main.dol` do `.rvz` via `dolphin-emu-nogui`
5. Roda `gekko-recomp translate` com symbols + config HLE
6. Gera `legostarwarsthevideogame.aarch64`

---

## 📦 Método 3: Docker (Se Tiver Docker Desktop)

```bash
docker run -it --rm \
  -v "C:\Users\SeuUser\Desktop\DubleDash\ports_test\legostarwarsthevideogame:/port" \
  ubuntu:24.04

# Dentro do container:
apt update && apt install -y git cmake g++ meson ninja-build dolphin-emu
cd /port && ./build.sh
```

---

## 🎮 Instalação no R36S

### Via PortMaster (Recomendado)
1. Copie a pasta `legostarwarsthevideogame/` para `/roms/ports/`
2. Certifique-se que tem:
   - `/roms/ports/legostarwarsthevideogame/legostarwarsthevideogame.aarch64`
   - `/roms/ports/legostarwarsthevideogame/gamefiles/SEU_DISCO.rvz`
3. Abra PortMaster → Ports → LEGO Star Wars

### Estrutura Final no Dispositivo
```
/roms/ports/legostarwarsthevideogame/
├── legostarwarsthevideogame.aarch64    # Binário nativo ARM64
├── LEGO Star Wars The Video Game.sh    # Launcher
├── portverse.cfg                       # Config (editável)
├── GL5E4F.cfg                          # HLE config
├── gamefiles/
│   └── LEGO Star Wars - The Video Game (USA).rvz
├── saves/                              # Memory cards (auto)
└── cache/                              # Cache tradução (auto)
```

---

## 🔧 Primeiro Launch

1. **Primeira execução:** Traduz o DOL (~3-10 min no RK3326, barra de progresso)
2. **Compila shaders:** ~1-2 min (só na primeira vez)
3. **Execuções seguintes:** Instantâneo (cache em `cache/`)

---

## 🐛 Troubleshooting

| Problema | Solução |
|----------|---------|
| "No disc image found" | Coloque `.rvz/.iso/.gcm` em `gamefiles/` |
| Build falha no link (OOM) | Precisa 4+ GB RAM - use GitHub Actions |
| Dolphin não extrai main.dol | Use Dolphin GUI: Properties → Filesystem → Extract sys/main.dol |
| Trava na tradução | Verifique se `GL5E4F.symbols.txt` e `GL5E4F.cfg` batem |
| FPS baixo | Aumente `RENDER_DIVISOR` para 3, baixe `FPS` para 20 |
| Cores estranhas | Ajuste `SATURACAO`/`CONTRASTE` em `portverse.cfg` |

---

## 📚 Referências

- **gc-recomp:** https://github.com/Producdevity/gc-recomp (GPL-3.0)
- **Starlet:** https://github.com/Producdevity/starlet (GPL-3.0)
- **Symbol map:** lsw1-decomp por ellierocks767 (CC0)
- **Portverse Cube:** Framework original por Producdevity

---

## 🔄 Atualizações Futuras

### Atualizar Port (novas otimizações)
```bash
# 1. Edite arquivos locais
# 2. Commit + push
git add . && git commit -m "Otimizações" && git push

# 3. Nova release do disco (opcional)
gh release create game-disc-v2 gamefiles/*.rvz

# 4. Rode workflow com nova tag
# release_tag: game-disc-v2
```

### Adicionar Tradução PT-BR
1. Gere `traducao.pvt` com `gc-recomp-pvt-build`
2. Coloque na raiz do port
3. `IDIOMA=pt` em `portverse.cfg`

---

## ✅ Checklist Pós-Build

- [ ] `legostarwarsthevideogame.aarch64` existe e é executável
- [ ] `file` mostra `ELF 64-bit LSB executable, ARM aarch64`
- [ ] Copiado para `/roms/ports/legostarwarsthevideogame/`
- [ ] Disco em `gamefiles/`
- [ ] Launch pelo PortMaster funciona
- [ ] Primeira tradução completa (barra chega a 100%)
- [ ] Shaders compilam (tela preta 1-2 min)
- [ ] Jogo roda jogável
- [ ] Save/Load memory card funciona

---

## 📞 Suporte

- **Issues do repo:** https://github.com/caickroberto4-lang/lswrg/issues
- **Portverse Discord:** #gc-recomp-ports
- **Logs:** `$GAMEDIR/log.txt` (gerado pelo launcher)

---

*Gerado em 2026-12-23 para continuação em outra máquina.*