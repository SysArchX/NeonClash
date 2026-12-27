# Neon Clash

Jogo de luta 2D lateral (personagens 3D, câmera de lado) PvP 1v1 para dois jogadores na mesma rede Wi-Fi, modo offline contra IA, desbloqueio por XP e armas visíveis na mão. Feito em Godot 4.8 (GL Compatibility), com exportação nativa para Android.

A partir da 2.1.0 o jogo se passa em uma arena ao entardecer: céu com sol, nuvens e montanhas em camadas, pagodes, árvores, portal (torii), lanternas, estandartes e partículas (brasas, folhas e pássaros).

A partir da 2.2.0 todos os personagens usam o mesmo estilo (KayKit, chibi low-poly) e vêm com animações reais de arma: 9 lutadores, habilidade individual com cooldown, guarda/bloqueio com quebra após 3 bloqueios, penalidade para spam, IA que aprende com o jogador, e o cenário muda a cada round entre 4 temas (ENTARDECER, INVERNO, OUTONO, NOITE). As faíscas e efeitos são partículas suaves, não mais quadrados.

## Como jogar

1. Instale o APK da release (ex.: `NeonClash2.2.0.apk`) nos dois celulares Android.
2. Conecte os dois celulares na mesma rede Wi-Fi.
3. Em um aparelho, toque em **CRIAR SALA**. O jogo mostra "SALA CRIADA" e fica aguardando.
4. No outro aparelho, abra o jogo e toque em **ENTRAR NA SALA**.
5. O host é encontrado automaticamente por broadcast UDP. A luta começa sozinha.

O primeiro a vencer 3 rounds ganha a partida. Use **REVANCHE** no fim para jogar de novo.

## Controles

**Android (toque):**

- **Joystick (lado esquerdo):** arraste para qualquer direção. O analógico completo.
  - Esquerda/direita: andar.
  - Cima: pular.
  - Baixo: esquiva (passo para trás no chão, queda rápida no ar).
  - Empurrar duas vezes para o mesmo lado: dash para esquerda/direita.
- **Botões (lado direito, só ícones):**
  - **Soco**: golpe rápido com a arma.
  - **Chute**: golpe mais forte e maior alcance.
  - **Tiro**: ataque à distância.
  - **Super**: golpe especial com lâminas de energia (quando a barra estiver cheia).
- **Pausa:** botão **II** no topo da tela. Abre CONTINUAR, REINICIAR PARTIDA, SAIR PARA O MENU e FECHAR JOGO (no modo online o jogo não congela para o outro jogador).
- Durante ataques e super o personagem continua livre para andar, pular e atacar sem cooldown de movimento.
- O celular vibra ao acertar, ao levar dano, no super, na queda e no K.O.

**Teclado (teste no PC):**

- `A/D` ou setas: mover
- `W` ou `Seta para cima`: pular
- `J`: soco
- `K` ou `I`: chute
- `U` ou `E`: ataque à distância
- `Espaço` ou `Shift`: dash
- `L` ou `O`: super
- `Esc` ou `P`: pausar / continuar

## Personagens, armas e golpes

Todos os 9 lutadores vêm do mesmo pacote (KayKit) e usam animações reais de arma: a arma fica na mão (handslot) e o golpe é a animação do pacote (1H/2H/Dualwield melee, arco/besta, magia). A arma tem rastro de luz (trail) medido pelo tamanho real da mesh. O dano é calculado no momento do contato, com o alcance da arma e a investida do golpe.

| Personagem | Arma visual | Habilidade (botão Q/H) | Super |
| --- | --- | --- | --- |
| CAVALEIRO | Espada 1H + escudo | Investida (charge) | Corte Relâmpago |
| BÁRBARO | Machado 2H | Pancada no chão (quake) | Punho de Ferro |
| MAGO | Cajado 2H | Bola de fogo (blast) | Pulso de Energia |
| LADINO | Adaga + besta | Teleporte (teleport) | Vendaval |
| ASSASSINO | Adaga + besta | Rajada de flechas (pierce) | Tiro de Canhão |
| ESQ. GUERREIRO | Espada 1H + escudo | Investida (charge) | Corte Relâmpago |
| ESQ. MAGO | Cajado 2H | Bola de fogo (blast) | Pulso de Energia |
| ESQ. LADINO | Adaga + besta | Teleporte (teleport) | Vendaval |
| ESQ. BRUTO | Machado 2H | Pancada no chão (quake) | Punho de Ferro |

Defesa: segure o botão de guarda (ou `B`) para levantar o escudo; até 3 bloqueios em 1,6 s; o 3º (ou um golpe forte/super) quebra a guarda e atordoa. Repetir o mesmo ataque leve em 1,4 s deixa o golpe mais lento e fraco (anti-spam). A IA aprende com o jogador (distância, golpes, guarda) e adapta bloqueio, esquiva e contra-ataque.

No super o cenário escurece (modo sombra), o tempo fica lento, aparecem faixas de cinema, linhas de velocidade, o nome do golpe e uma sequência de cortes de luz.

## Tela de carregamento

O app mostra a arte de abertura (splash) do engine e depois uma tela de carregamento com barra de progresso e dicas, enquanto a cena principal é carregada em segundo plano. A tela preta não aparece mais na abertura.

## Rede

- Jogo: ENet UDP na porta `47777`
- Descoberta automática: UDP broadcast na porta `47778`
- O host é autoritativo sobre HP, combate, rounds e placar.
- A rede precisa permitir tráfego UDP entre os aparelhos (sem isolamento de clientes no roteador).

## Estrutura

- `loader.tscn` / `loader.gd`: tela de carregamento com barra de progresso
- `main.gd`: menu, HUD, rede, combate, rounds, câmera, super cinematográfico, pausa, pausa tátil e efeitos
- `sunset_world.gd`: cenário procedural ao entardecer (céu, montanhas, palco, portal, lanternas, partículas)
- `player.gd`: personagem, animações, investida, ataque, dash, super, dano, KO e modo sombra
- `weapon_rig.gd`: armas procedurais presas às mãos, inércia e rastro de lâmina
- `weapon_swing.gd`: modificador de esqueleto que executa o golpe com a arma
- `touch_controls.gd`: joystick completo (esquerda) e 4 botões com ícones (direita)
- `hud_bar.gd`: barras de HP e energia
- `shaders/`: céu do entardecer, faixas de velocidade, estandarte, feixes de luz e vinheta
- `assets/`: personagens, áudios, fonte, ícones e arte de abertura (`assets/ui/splash.png`)
- `reference/`: prints de batalha do Shadow Fight 3 usados só como referência visual (não fazem parte do APK e não são versionados)
- `export_presets.cfg`: preset de exportação Android (`com.sysarchx.neonclash`)
- `CREDITS.md`: autores e licenças dos recursos

## Exportar o APK

Requisitos: Godot 4.8, templates de exportação Android 4.8, Android SDK, JDK 17.

O nome do APK segue a versão do jogo: `NeonClash<versão>.apk` (ex.: `NeonClash2.1.0.apk`).
Ao subir uma versão nova:
1. Atualize `config/version` em `project.godot`.
2. Atualize `version/code`, `version/name` e `export_path` em `export_presets.cfg`.
3. Gere o APK, alinhe e assine.
4. Crie uma release nova para a versão (ex.: `v2.1.0`) e anexe o APK com o nome da versão. Não substitua releases antigas.

```bash
# importar recursos
~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --import

# gerar APK de debug
~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . \
  --export-debug "Android" build/NeonClash2.1.0.apk

# alinhar e assinar
zipalign -f -p 4 build/NeonClash2.1.0.apk build/NeonClash2.1.0_aligned.apk
apksigner sign --ks ~/.android/debug.keystore --ks-pass pass:android \
  --key-pass pass:android --out build/NeonClash2.1.0.apk build/NeonClash2.1.0_aligned.apk
apksigner verify build/NeonClash2.1.0.apk
```

Perfis de teste por linha de comando:

```bash
# host e cliente na mesma máquina/rede
godot --headless --path . -- --test-host
godot --headless --path . -- --test-join
```

## Créditos

Veja `CREDITS.md`.
