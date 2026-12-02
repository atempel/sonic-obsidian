# Microsoft Store — o que preencher no envio

> **Textos da ficha:** a fonte da descrição, dos recursos, das legendas das capturas e das palavras-chave é [`store/listing/LISTING.md`](../../store/listing/LISTING.md) (en e pt-BR), a redação enviada na 0.11.0. Este guia cobre os outros campos do envio e não repete esses textos. Esses textos estão **desatualizados** em relação à ficha publicada e serão substituídos (aviso no topo do `LISTING.md`); regra dos textos: [guia da Store](microsoft-store.md#6-textos-da-ficha-sem-nomes-de-terceiros).

Respostas prontas para a submissão no Partner Center (primeira versão: 0.11.0, enviada para a certificação em 2026-11-27). Os textos e as imagens da ficha que foram de fato usados vieram do material `store/listing/` feito numa sessão à parte (descrição, recursos, legendas, palavras-chave); este arquivo cobre os demais campos. Complementa o [guia da Store](microsoft-store.md). As seções seguem a ordem da página **Submission** do Partner Center. Nas listagens, os limites de caracteres são da Microsoft; os textos abaixo já cabem neles.

## 1. Pricing and availability

| Campo | Resposta |
|---|---|
| Markets | Todos (padrão) |
| Visibility | **Public audience** · *Make this product available and discoverable in the Store* |
| Schedule / Publish date | Ver "Submission options" (seção 6): segurar a publicação depois da certificação |
| Pricing | **Free** |
| Free trial | No free trial |
| Sale pricing | nada |

## 2. Properties

| Campo | Resposta |
|---|---|
| Category | **Music** (subcategoria: nenhuma) |
| Privacy policy URL | `https://atempel.github.io/sonic-obsidian/privacy/` |
| Website | `https://atempel.github.io/sonic-obsidian/` |
| Support contact info | `https://github.com/atempel/sonic-obsidian/issues/new/choose` (ou o seu e-mail, se preferir) |
| Game settings | não se aplica (não é jogo) |
| Display mode | deixar como está |

**Product declarations** (só marcar o que é verdade):
- ☐ This app allows users to make purchases… → **não**
- ☐ This app has been tested to meet accessibility guidelines → **não** (não fizemos o teste formal)
- ☑ Customers can install this app to alternate drives or removable storage → **sim** (padrão)
- ☑ Windows can include this app's data in automatic backups to OneDrive → **sim** (padrão)
- ☐ This app depends on non-Microsoft drivers or NT services → **não**
- ☐ Pen / touch / Xbox / etc. → **não**

**System requirements:**
- Minimum › Graphics: **DirectX 11** (o WebGL 2 do Chromium roda sobre o Direct3D 11).
- Minimum › Memory: **4 GB**. Recommended › Memory: **8 GB**.
- O resto em branco.

## 3. Age ratings (questionário IARC)

- E-mail: o seu.
- Category: **"All Other App Types"** (não é jogo, rede social, navegador nem loja).
- Respostas: **No** para tudo — violência, medo, sexualidade, linguagem, drogas, apostas, interação entre usuários, compartilhar localização, dados pessoais compartilhados com terceiros, compras digitais, acesso irrestrito à internet (os links do app abrem páginas específicas do GitHub no navegador do sistema; o app não tem navegador próprio).
- Classificação esperada: livre (3+ / Everyone).

## 4. Packages

- Enviar `SonicObsidian-Store-x64.msix` (artifact `sonic-obsidian-msix-61da9d8…` do workflow `msix` na `rc/v0.11.0`).
- Device families: **Windows 10/11 Desktop** (marcado sozinho pelo pacote; desmarcar Xbox/Holographic/Team se aparecerem).
- O pacote declara **en-US** e **pt-BR**: o Partner Center cria uma listagem para cada idioma (seção 5).

## 5. Store listings

Preencher **English (United States)** e **Português (Brasil)**. Os dois usam as mesmas capturas.

### Screenshots e imagens de divulgação
Usar as capturas e as imagens de divulgação já criadas para a Store (feitas numa sessão à parte, fora do repositório). Requisitos da Store para as capturas de desktop: PNG, 1366×768 ou maior.

### Product name
`Sonic Obsidian` (já reservado).

### Description
Colar de [`store/listing/LISTING.md`](../../store/listing/LISTING.md) (*Description* / *Descrição*).

### What's new in this version
Primeira versão: deixar em branco. Nas próximas, usar o topo do `.github/release-notes.md` da versão.

### Product features e legendas das capturas
Colar de [`store/listing/LISTING.md`](../../store/listing/LISTING.md) (*Product features* e *Screenshot captions*, nos dois idiomas).

### Additional system requirements (opcional)
- en: `A GPU with WebGL 2 support (DirectX 11). Audio playing on the PC.`
- pt-BR: `Placa de vídeo com suporte a WebGL 2 (DirectX 11). Áudio tocando no PC.`

### Campos extras (Additional information)

| Campo | Resposta |
|---|---|
| Short title | `Sonic Obsidian` |
| Sort title / Voice title | em branco |
| Short description (en) — diverge da *Short description* do `LISTING.md`; não se sabe qual foi enviada (#236) | `A MilkDrop-style audio visualizer: whatever your PC plays turns into live, music-reactive visuals.` |
| Short description (pt-BR) — idem, *Descrição curta* | `Um visualizador de áudio no estilo MilkDrop: o que o seu PC toca vira visual ao vivo, no ritmo da música.` |
| Search terms (até 7) | ver `store/listing/LISTING.md` (*Search terms* / *Palavras-chave*) |
| Copyright and trademark info | `© 2026 Alexandre Tempel. Butterchurn © Jordan Berg (MIT). Presets by their credited authors.` |
| Additional license terms | `MIT License — https://github.com/atempel/sonic-obsidian/blob/main/LICENSE` |
| Developed by | `Alexandre Tempel` |

## 6. Submission options

**Publishing hold options:** *Don't publish this submission until I select Publish now* — assim você escolhe o momento depois que a certificação passar.

**Notes for certification** (inglês):

```
Sonic Obsidian is a music visualizer. It analyzes the system audio output (Windows loopback through Chromium's getDisplayMedia) and draws visuals that react to it. To test: open the app, then play any audio on the PC (for example a YouTube video in a browser); the visual starts reacting within about two seconds. With no audio playing, the app shows a "silence" message, which is expected.
No account, login, purchase or network connection is needed. The app does not use the microphone or the camera, and it does not record or send audio anywhere.
Keyboard: Right/Left arrows change presets, F toggles fullscreen, ? lists every shortcut.
The visuals contain flashing lights by design; a photosensitivity warning is in the description.
```

**Restricted capabilities › runFullTrust** (justificativa):

```
Desktop audio visualizer built with Electron; it needs full trust to capture the system's audio output (WASAPI loopback) and render it with WebGL.
```

Depois: **Submit to the Store**.
