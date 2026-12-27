# Neon Clash

Jogo de luta 2D lateral (personagens 3D, câmera de lado) PvP 1v1 para dois jogadores na mesma rede Wi-Fi, modo offline contra IA, desbloqueio por XP e armas visíveis na mão. Feito em Godot 4.8 (GL Compatibility), com exportação nativa para Android.

## Como jogar

1. Instale o APK da release (ex.: `NeonClash2.0.1.apk`) nos dois celulares Android.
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
  - **Soco**: golpe rápido e combos.
  - **Chute**: golpe mais forte e maior alcance.
  - **Tiro**: ataque à distância.
  - **Super**: golpe especial com lâminas de energia (quando a barra estiver cheia).
- Durante ataques e super o personagem continua livre para andar, pular e atacar sem cooldown de movimento.

**Teclado (teste no PC):**

- `A/D` ou setas: mover
- `W` ou `Seta para cima`: pular
- `J`: soco
- `K` ou `I`: chute
- `U` ou `E`: ataque à distância
- `Espaço` ou `Shift`: dash
- `L` ou `O`: super
- `Esc`: pausar / sair

## Personagens e armas

| Personagem | Arma visual | Super |
| --- | --- | --- |
| SAMURAI | Katana | Corte Relâmpago |
| ROBÔ | Manoplas de energia | Punho de Ferro |
| ANDROIDE | Mangual de corrente | Pulso de Energia |
| NINJA | Kunai dupla | Vendaval |
| SOLDADO | Blaster | Tiro de Canhão |

Cada arma é presa à mão do osso da mão e acompanha as animações. No super aparecem lâminas de energia nas duas mãos.

## Rede

- Jogo: ENet UDP na porta `47777`
- Descoberta automática: UDP broadcast na porta `47778`
- O host é autoritativo sobre HP, combate, rounds e placar.
- A rede precisa permitir tráfego UDP entre os aparelhos (sem isolamento de clientes no roteador).

## Estrutura

- `main.gd`: menu, HUD, rede, combate, rounds, câmera e efeitos
- `player.gd`: personagem, animações, ataque, dash, super, dano e KO
- `weapon_rig.gd`: armas procedurais presas às mãos e lâminas de energia do super
- `touch_controls.gd`: joystick completo (esquerda) e 4 botões com ícones (direita)
- `hud_bar.gd`: barras de HP e energia
- `shaders/`: grade neon do ringue e vinheta
- `assets/`: arena, personagens, áudios e fonte
- `export_presets.cfg`: preset de exportação Android (`com.sysarchx.neonclash`)
- `CREDITS.md`: autores e licenças dos recursos

## Exportar o APK

Requisitos: Godot 4.8, templates de exportação Android 4.8, Android SDK, JDK 17.

O nome do APK segue a versão do jogo: `NeonClash<versão>.apk` (ex.: `NeonClash2.0.1.apk`).
Ao subir uma versão nova:
1. Atualize `config/version` em `project.godot`.
2. Atualize `version/code`, `version/name` e `export_path` em `export_presets.cfg`.
3. Gere o APK, alinhe e assine.
4. Crie uma release nova para a versão (ex.: `v2.0.1`) e anexe o APK com o nome da versão. Não substitua releases antigas.

```bash
# importar recursos
~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . --import

# gerar APK de debug
~/godot/Godot_v4.8-stable_linux.x86_64 --headless --path . \
  --export-debug "Android" build/NeonClash2.0.1.apk

# alinhar e assinar
zipalign -f -p 4 build/NeonClash2.0.1.apk build/NeonClash2.0.1_aligned.apk
apksigner sign --ks ~/.android/debug.keystore --ks-pass pass:android \
  --key-pass pass:android --out build/NeonClash2.0.1.apk build/NeonClash2.0.1_aligned.apk
apksigner verify build/NeonClash2.0.1.apk
```

Perfis de teste por linha de comando:

```bash
# host e cliente na mesma máquina/rede
godot --headless --path . -- --test-host
godot --headless --path . -- --test-join
```

## Créditos

Veja `CREDITS.md`.
