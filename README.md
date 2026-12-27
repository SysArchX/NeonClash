# Neon Clash

Jogo 3D de luta PvP 1v1 para dois jogadores na mesma rede Wi-Fi. Feito em Godot 4.8 (GL Compatibility), com exportação nativa para Android.

## Como jogar

1. Instale o APK `build/neonclash.apk` nos dois celulares Android.
2. Conecte os dois celulares na mesma rede Wi-Fi.
3. Em um aparelho, toque em **CRIAR SALA**. O jogo mostra "SALA CRIADA" e fica aguardando.
4. No outro aparelho, abra o jogo e toque em **ENTRAR NA SALA**.
5. O host é encontrado automaticamente por broadcast UDP. A luta começa sozinha.

O primeiro a vencer 3 rounds ganha a partida. Use **REVANCHE** no fim para jogar de novo.

## Controles

**Android (toque):**

- Joystick à esquerda: mover
- **SOCO**: soco rápido e combo
- **CHUTE**: chute mais forte e alcance maior
- **DASH**: esquiva rápida
- **SUPER**: golpe especial (quando a barra de energia estiver cheia)

**Teclado (teste no PC):**

- `WASD` ou setas: mover
- `J`: soco
- `K`: chute
- `Espaço`: dash
- `L`: super
- `Esc`: pausar / sair

## Rede

- Jogo: ENet UDP na porta `47777`
- Descoberta automática: UDP broadcast na porta `47778`
- O host é autoritativo sobre HP, combate, rounds e placar.
- A rede precisa permitir tráfego UDP entre os aparelhos (sem isolamento de clientes no roteador).

## Estrutura

- `main.gd`: menu, HUD, rede, combate, rounds, câmera e efeitos
- `player.gd`: personagem, animações, ataque, dash, super, dano e KO
- `touch_controls.gd`: joystick e botões multitoque
- `hud_bar.gd`: barras de HP e energia
- `shaders/`: grade neon do ringue e vinheta
- `assets/`: arena, personagens, áudios e fonte
- `export_presets.cfg`: preset de exportação Android (`com.sysarchx.neonclash`)
- `CREDITS.md`: autores e licenças dos recursos

## Exportar o APK

Requisitos: Godot 4.8, templates de exportação Android 4.8, Android SDK, JDK 17.

```bash
# importar recursos
~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --import

# gerar APK de debug assinado
~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . \
  --export-debug "Android" build/neonclash.apk
```

Perfis de teste por linha de comando:

```bash
# host e cliente na mesma máquina/rede
godot --headless --path . -- --test-host
godot --headless --path . -- --test-join
```

## Créditos

Veja `CREDITS.md`.
