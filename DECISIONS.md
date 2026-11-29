# Decisões — Sonic Obsidian

Registro cronológico: o quê, por quê e alternativas descartadas. Quando passar de ~15 entradas, mover as mais antigas para `decisions/NNN-slug.md` e deixar aqui um índice de uma linha por decisão.

## 2026-03 — Stack v1: Python nativo (substituída)
- **Decisão:** Python + PyAudioWPatch (WASAPI loopback) + NumPy FFT + Pygame, com ModernGL/GLSL planejado para a Fase 3.
- **Por quê:** o browser não capturava o áudio do sistema sem fricção; a via nativa resolvia isso.
- **Resultado:** Fase 1 entregue (4 modos 2D, controles de ganho/graves, fullscreen) — preservada em `legacy/python/`. PRD e plano originais em `docs/legacy/`.

## 2026-11-08 — Motor visual: Butterchurn
- **Decisão:** usar o [Butterchurn](https://github.com/jberg/butterchurn) (MilkDrop 2 em WebGL 2, licença MIT) como motor de renderização, com o pacote `butterchurn-presets`.
- **Por quê:** testado e aprovado; entrega pronta a Fase 3 inteira da v1 (shaders estilo MilkDrop, presets, transições), que era a parte mais difícil. Abre o acervo de presets `.milk` da comunidade (via conversão).
- **Atenção:** o repositório upstream tem pouca atividade recente — tratar como dependência estável, fixar versão.
- **Descartado:** continuar escrevendo shaders próprios em ModernGL (muito trabalho para chegar abaixo do que já existe); projectM nativo (C++, LGPL, integração mais pesada).

## 2026-11-08 — Shell desktop: Electron (por ora)
- **Decisão:** app Electron. A captura usa `session.setDisplayMediaRequestHandler` devolvendo `audio: 'loopback'`, suportado no Windows, e o stream vai para um `AudioContext` conectado ao Butterchurn.
- **Por quê:** é o caminho mais curto para loopback do sistema + WebGL 2 no mesmo processo, e a UI desenhada (React/JSX no protótipo) migra direto.
- **Consequência:** o loopback do Chromium captura a mixagem do sistema; **seleção de dispositivo de saída** (P0 na v1) deixa de ser trivial e vira investigação na Fase 3.
- **Descartado (por ora):** Tauri — exigiria WASAPI em Rust + ponte de áudio até a WebView; reavaliar só se tamanho/memória do Electron incomodarem.

## 2026-11-08 — Python encostado, não apagado
- **Decisão:** `visualizer.py` e docs v1 ficam em `legacy/` como referência (pipeline FFT, beat detection, os 4 modos 2D que podem virar camadas próprias).
- **Por quê:** histórico útil e zero custo de manter; nada nele roda junto com o app novo.

## 2026-11-08 — Estrutura de workspace (workspace//kit)
- **Decisão:** adotar as camadas do [workspace//kit](https://github.com/atempel/workspace-kit): humana (PROJECT/CONTEXT/DECISIONS/TASKS/SESSIONS + `queue/`) e de agente (CLAUDE.md → AGENTS.md + skills em `.claude/skills/`), com o PRD como arquivo âncora.
- **Divisão com o Notion:** o repo é a fonte da documentação técnica e do histórico de decisões; o Notion guarda planejamento/reflexão e o **estado** do projeto (Última ação, Próximo passo) na Tabela Meus Projetos, atualizado pela skill `encerrar-sessao`.

## 2026-11-08 — Ambiente de dev: Claude Code na nuvem + validação no Windows por build de CI
- **Decisão:** desenvolver no Claude Code na nuvem (claude.ai/code, container Linux) e validar no Windows rodando um build gerado pelo GitHub Actions (`windows-latest`), baixado como artifact. **Nada de Node/npm instalado no host Windows.**
- **Por quê:** o usuário não quer toolchain no host. O loopback do Chromium só existe no Windows, então a nuvem serve para escrever, compilar e checar tipos, mas não para ouvir/ver o app; o executável vindo do CI fecha essa lacuna sem instalar nada.
- **Consequências:**
  - O spike (spec 001) ganha um P0: workflow que gera o app Windows (pasta/zip portátil, sem instalador e sem assinatura) a cada push na branch.
  - Na nuvem o `npm install` roda com `ELECTRON_SKIP_BINARY_DOWNLOAD=1` (hook `SessionStart` em `.claude/settings.json`); o binário do Electron só é baixado no CI.
  - Ciclo de teste é mais lento que `npm run dev` com HMR: cada rodada = push → esperar CI → baixar zip → abrir. Critérios de aceite de áudio/fps só contam como verificados quando o usuário confirma rodando esse build.
  - Repo privado: minutos de runner Windows contam em dobro na cota do GitHub Actions.
- **Descartado:** WSL + `npm run dev` no Windows e Claude Code nativo no Windows (ambos exigem Node no host); Node portátil em zip (ainda é toolchain no host).

## 2026-11-08 — Uso do Butterchurn: dependência fixada, sem fork, com créditos
- **Decisão:** consumir `butterchurn` 2.6.7 e `butterchurn-presets` 2.4.7 do npm, com versão exata e sem fork. Créditos: seção no README, `THIRD_PARTY_NOTICES.md` (texto MIT integral, copiado para a pasta do app pelo electron-builder) e o nome do preset sempre visível com o autor.
- **Por quê:** o app só usa a API pública (`createVisualizer`, `connectAudio`, `loadPreset`, `setRendererSize`, `render`). Um fork nos tornaria mantenedores de um motor WebGL sem ganho. Como o Vite embute o Butterchurn no JS do renderer, o LICENSE de `node_modules` não iria junto, e por isso existe o arquivo de avisos.
- **Escada se precisar mexer no motor:** (1) `patch-package` para um ajuste pontual; (2) fork `atempel/butterchurn` mantendo histórico, LICENSE e copyright, usado como dependência git; (3) vendorizar só em último caso. Cada degrau vira uma entrada aqui.
- **Descartado:** fork já no início; Butterchurn 3.0 (ainda em beta).

## 2026-11-08 — Spike 001: respostas (issue #4)
Validado pelo usuário no Windows com o build do CI (`sonic-obsidian-win-2545cbb`), monitor 1080p a 180 Hz, saída de áudio pelo Voicemeeter.
- **O handler evita mesmo o seletor de tela?** Sim. `setDisplayMediaRequestHandler` com `useSystemPicker: false`, respondendo `{ video: primeira tela, audio: 'loopback' }`: nenhum diálogo, e o visual reagiu em ~2 s depois de abrir.
- **Custo da track de vídeo, e dá para pará-la sem derrubar o áudio?** Dá para parar. O renderer pede vídeo mínimo (1×1, 1 fps) e para a track logo após o `getDisplayMedia`; a track de áudio ficou `live` a sessão inteira, inclusive com a música pausada e retomada. O custo de CPU da track de vídeo enquanto ativa **não foi medido**: ela vive só alguns milissegundos, então deixou de importar.
- **Template:** `electron-vite` 6 (uma config para main e renderer, `npm run dev` direto) + `electron-builder` 26 só para empacotar (`--win --dir`, pasta portátil). Descartado: Electron Forge + Vite (plugin experimental, três configs Vite, e o PRD já previa electron-builder na Fase 4).
- **Outras descobertas:**
  - `autoplayPolicy: 'no-user-gesture-required'` na janela é necessário para o AudioContext não nascer suspenso, o que exigiria um clique.
  - A CSP do renderer precisa de `'unsafe-eval'`, porque o Butterchurn compila as equações dos presets com `new Function`.
  - O loop segue o `requestAnimationFrame`, então o fps acompanha a taxa de atualização do monitor (180 fps num monitor de 180 Hz). Limitar o fps (para poupar GPU) fica como pergunta para a Fase 1.
  - Saída por um dispositivo virtual (Voicemeeter) funciona. Fone Bluetooth/USB como saída padrão **não foi testado** (o usuário não tem outro dispositivo).
- **Conclusão:** a premissa da stack v2 está provada. Segue para a Fase 1.

## 2026-11-08 — Spec 002: biblioteca de presets
- **Decisão:** a biblioteca junta o pacote padrão e os pacotes extras que já vêm no `butterchurn-presets` (Extra, Extra2, MD1): 395 presets, deduplicados por nome e em ordem alfabética, com o nome inteiro (que carrega o autor). Os extras entram por `import()` dinâmico depois do primeiro quadro (~85 ms medidos na nuvem), e a abertura continua reagindo em ~2 s no Windows.
- **CSP:** `img-src 'self' data: blob:`, porque alguns presets trazem texturas embutidas como imagens `data:`. Sem isso eles renderizavam sem a textura, e isso já acontecia no build do spike.
- **Descartado:** carregar tudo de forma síncrona no início (+1,7 MB de JS antes do primeiro quadro); os pacotes `Minimal` e `NonMinimal`, que são recortes dos mesmos presets.

## 2026-11-08 — Interface v3: modelo de navegação combinado
- **Decisão:** o **Palco** é a tela padrão (só o visual; faixa de controle aparece com o mouse e some em 2,5 s). A **Biblioteca** é uma gaveta oculta à esquerda (`L`, botão na faixa ou alça na borda). O **Rack** é um modo de visualização compacto, sempre por cima (`M`). **Ajustes rápidos** (`,`) num painel lateral; **Configurações** (`Ctrl+,`) em tela própria por cima do visual, com salvamento automático. **Setup** nunca bloqueia: o app abre tocando; boas-vindas e diagnósticos são não-modais e só aparecem quando algo pede.
- **Por quê:** o usuário escolheu, entre as propostas A (Palco), B (Biblioteca) e C (Rack) do Claude Design, combinar as três como lugares do mesmo app em vez de alternativas.
- **Referência:** [docs/design/v3-modelo-de-navegacao.md](docs/design/v3-modelo-de-navegacao.md) e o artefato "Sonic Obsidian" no Claude Design (páginas *Palco integrado*, *Configurações*, *Setup*, *Estúdio*, *Propostas*).
- **Atalhos v3 são os definitivos** e substituem os provisórios da spec 002 (`R` deixa de ser "aleatório" e vira rotação; blend sai das teclas `1`–`3` e vai para os ajustes rápidos).
- **Descartado:** Carbon Edition (identidade IBM, conteúdo da v1 Python) e a triagem de UI de `queue/2026-11-08-revisao-ui-presets.md`, que fica como histórico.

## 2026-11-08 — Fontes de áudio além do loopback
- **Decisão:** quatro fontes, escolhidas na faixa ou nas Configurações: **áudio do sistema** (padrão), **microfone**, **arquivo** (escolher ou arrastar; mp3, wav, flac, ogg, m4a) e **SoundCloud** (colar URL). Arquivo e SoundCloud são fontes temporárias com transporte próprio e botão "voltar ao áudio do sistema".
- **SoundCloud é condicional:** desde mai/2026 as chaves da API só saem para assinantes Artist Pro; os streams agora são HLS AAC (exige `hls.js`); CORS dos segmentos não é documentado; os termos proíbem download/cache e *stream capture* e exigem crédito + link para a faixa. Entra só depois do spike [007](docs/specs/007-spike-soundcloud.md). Plano B: player oficial (widget) dentro do app, analisado pelo próprio loopback.
- **Não fazer:** baixar ou cachear faixas do SoundCloud; contornar CORS ou limites da API pelo main process.

## 2026-11-08 — Presets do usuário e controle por IA via MCP (escopo novo)
- **Decisão:** entram no produto (revoga o "editor de presets fora de escopo" do PRD v2):
  1. **Importar `.milk`** (escolher ou arrastar) e um **Estúdio de presets** para criar/remixar no formato `.milk`, com prévia ao vivo, erros por linha e histórico de versões. Presets de terceiros nunca são editados no lugar: viram "Remix de …" com o crédito original preservado.
  2. O app é um **servidor MCP local**, desligado por padrão: qualquer ferramenta de IA do usuário (Claude, Cursor, etc.) controla o app ao vivo e cria presets. **O Sonic Obsidian não embute IA nem depende de um provedor.**
- **Condição de segurança (inegociável):** preset vindo de fora — arquivo, Estúdio ou MCP — **nunca vira JavaScript**. No Butterchurn 2.x as equações viram JS via `new Function` no renderer; aceitar presets externos nesse modelo é execução arbitrária de código. Por isso o escopo novo depende da decisão abaixo.
- **Detalhes:** [docs/architecture.md](docs/architecture.md).

## 2026-11-08 — Proposta: migrar para Butterchurn 3.0 (equações em WebAssembly) — pendente do spike 006
- **Proposta:** `butterchurn@3.0.0-beta.5` + `butterchurn-presets@3.0.0-beta.4` com `onlyUseWASM: true`. No 3.x as equações EEL do MilkDrop são compiladas para WebAssembly (`eel-wasm`) só com imports matemáticos: sem acesso a DOM, `window` ou IPC. Presets externos passam a ser seguros por construção, e a CSP pode trocar `'unsafe-eval'` por `'wasm-unsafe-eval'`.
- **Por que reabre a entrada "Uso do Butterchurn" (que descartou o 3.0 por ser beta):** o escopo novo (presets do usuário e MCP) torna a execução de JS de terceiros o maior risco do projeto, e o 3.x é a saída sem fork. A master do Butterchurn está ativa (abr/2026), mas o beta não é promovido a estável desde jul/2025.
- **Riscos a validar no spike [006](docs/specs/006-spike-butterchurn3-milk.md):** o pacote publicado (não a master) carrega os presets 3.x só com WASM; desempenho igual ou melhor; o canvas de saída no 3.x usa contexto 2D (o WebGL vai num `OffscreenCanvas`), o que muda o `visualizer.ts`; o conversor `.milk` (dormente desde 2021) gera presets no formato 3.x.
- **Se o spike falhar:** presets externos ficam fora até haver sandbox equivalente; o MCP sobe só com ferramentas de controle (sem `create_preset`).

## 2026-11-08 — Spec 003: rotação automática e atalhos v3 no código
- **Decisão:** a rotação não tem timer próprio. O loop de render pergunta `rotation.due(now)` a cada quadro, e qualquer troca reinicia a contagem. Assim troca e render ficam no mesmo relógio, e com a janela minimizada o render e a rotação param juntos.
- **Atalhos v3 implementados:** `Espaço` aleatório, `←`/`→`, `R` liga e desliga a rotação, `[`/`]` mudam o intervalo (10/15/30/60/120 s). Os colchetes são lidos por `e.key` (caractere), não por `e.code` (posição física), porque no ABNT2 eles ficam em outras teclas. As letras usam `e.code`.
- **Blend em `src/renderer/src/config.ts`:** manual 0 s, automático 2,7 s, como constantes para os ajustes rápidos da Fase 2. As teclas `1`/`2`/`3` e o `R` aleatório da spec 002 saíram.

## 2026-11-08 — Design e código sincronizados por espelho versionado
- **Decisão:** o artefato do Claude Design é a fonte do desenho da interface; `docs/design/v3/` é um espelho somente leitura com a versão registrada em `SYNC.md`. A skill `sincronizar-design` checa a versão no início de toda tarefa de interface e sincroniza por PR. Afastamentos do desenho vão para `docs/design/v3/DIVERGENCIAS.md`, que a sessão de design lê ao voltar a refinar.
- **Por quê:** o código estava sendo planejado a partir de briefs copiados, sem as páginas e sem saber qual versão do protótipo valia; mudanças no design não chegavam ao repo.
- **Precedência:** fato técnico segue o repo (`docs/architecture.md`); comportamento e aparência seguem o protótipo na versão sincronizada.
- **Descartado:** apontar só o link do artefato (versão muda sem aviso e nem toda superfície lê artefatos); copiar páginas sem versão (vira cópia órfã).

## 2026-11-08 — Spec 004: janela sem moldura e limite de fps
- **Arrasto:** `frame: false` com uma área `-webkit-app-region: drag` (`#drag`) recuada 6 px das bordas, para o redimensionamento nativo continuar funcionando, e ativa só em janela. Em tela cheia ela some, porque regiões de drag engolem o `mousemove` e o cursor não conseguiria sumir. Controles da Fase 2 por cima do visual precisarão de `-webkit-app-region: no-drag`.
- **Tela cheia no renderer:** `BrowserWindow.setFullScreen` não aciona a Fullscreen API. O renderer considera tela cheia quando a janela ocupa a tela inteira (`innerWidth/innerHeight >= screen`).
- **Limite de fps:** pular quadros do `requestAnimationFrame` até completar o intervalo-alvo (tolerância de 1 ms, cadência sem acumular atraso). Em simulação deu 60 fps exatos em telas de 180/144/120/60 Hz, e no Windows ficou fixo em 60. Fica em `config.fpsLimit`, com padrão `'monitor'`; a UI entra em Configurações › Desempenho ("limite de fps", protótipo v3 `1794154301-3f85`) na Fase 2.
- **Resultado:** na máquina principal (RTX 3070, 1080p a 180 Hz), a GPU ficou ~20% com o limite e essencialmente igual sem ele, então o ganho não foi visível (critério 7 não atendido). O custo varia mais por preset do que pela taxa de quadros, o que reforça "pular presets abaixo de N fps" e "Ocultos por desempenho" (v3, Configurações › Desempenho).
- **Descartado:** `setTimeout` agendado (sai do vsync e gera tearing/jitter) e flags do Chromium para a taxa de quadros (globais, sem ajuste em tempo de execução).

## 2026-11-08 — Spec 005: ganho e estado de silêncio
- **Ganho:** em dB no `GainNode` antes do Butterchurn, com `setTargetAtTime` para não estalar. A faixa ficou em −12 a +12 dB, passos de 1 dB (igual ao slider do protótipo v3), depois que o teste mostrou que +6 a +9 dB levam a barra à metade com música em volume normal. O build testado ia até +24 dB com passos de 1,5. Teclas `+`/`−`/`0` provisórias (ver DIVERGENCIAS).
- **Silêncio:** RMS medido **antes** do ganho (limiar ~−66 dBFS, checado a cada 100 ms). Depois de 3 s o relógio do preset desacelera até 15% (`render({ elapsedTime })` com o tempo real × velocidade) e uma camada preta escurece ~35%, em rampa de 1 s. Depois de 10 s aparece "Nenhum som chegando", com texto e tempo do protótipo (Setup › "Sem som por 10 s"), em vez dos 3 s da spec, para a pausa entre faixas não disparar o aviso.
- **Risco que não se confirmou:** parte do movimento dos presets é calculada por quadro, mas a desaceleração ficou visível em todos os presets testados. Isso acontece porque o Butterchurn deriva o `fps` interno do `elapsedTime` recebido.
- **Descartado:** congelar a imagem (o usuário preferiu desacelerar e escurecer); pular quadros para desacelerar (fica picotado).

## 2026-11-08 — UI do overlay (Fase 2): Preact
- **Decisão:** a interface v3 por cima do visual (faixa, Biblioteca, busca, Ajustes rápidos, Configurações, setup) é escrita em **Preact** (`preact`, MIT) com JSX, compilada pelo `oxc` nativo do Vite 8 (`oxc.jsx.importSource: 'preact'`). Versão exata `preact@11.0.2` (spec 008; ver [docs/dependencias.md](docs/dependencias.md)). *Ajuste na 008:* o `@preact/preset-vite` previsto foi descartado, porque só traria HMR (`prefresh`) e exigiria `@babel/core`. Estado vem do Core (AppState + eventos, architecture §1); `@preact/signals` só entra se a spec 008 mostrar necessidade (registrar aqui).
- **Por quê:** a Fase 2 soma gavetas, menus, abas, foco e navegação por teclado e 8 seções de Configurações, o que em TypeScript puro vira muito código manual de estado e DOM. Preact dá o modelo de componentes do React com ~4 KB no renderer.
- **Regra de desempenho:** nada que muda a cada quadro passa pelo Preact. Medidor de nível, linha de progresso da rotação e fps atualizam o DOM direto (ref + `requestAnimationFrame`/tick do Core); componentes só re-renderizam em eventos (troca de preset, abrir gaveta, mudar ajuste).
- **Descartado:** React (o PRD v2 previa por o protótipo v1/v2 ser JSX, mas o protótipo v3 do Palco é HTML/JS puro, então não há migração direta a aproveitar; ~10× maior); TypeScript puro (sem dependência, mas caro de manter na escala da Fase 2).

## 2026-11-08 — Spec 008: núcleo de comandos e persistência
- **Core:** `src/renderer/src/core/` — `state.ts` (tipos, padrões e `sanitize*`: campo inválido volta ao padrão, JSON estranho nunca quebra), `events.ts` (emissor tipado), `commands.ts` (`Core.run(nome, args, origem)` com 23 comandos; erro de validação vira `{ ok: false }`, nunca exceção). O Core não toca Butterchurn nem áudio: `main.ts` assina `presetChanged`/`stateChanged` e aplica. `levelTick` sai do loop direto para os assinantes, ~10×/s, fora do store.
- **Sem `@preact/signals` por ora:** o emissor + `core.state` bastam para a 008; reavaliar na 009 quando houver componentes reais.
- **Persistência:** `src/main/store.ts` (`JsonStore`) em `userData`, debounce de 500 ms, escrita atômica (`.tmp` + `rename`), `flush` no `before-quit`; arquivo ilegível vira `.bak` e o app usa os padrões. O renderer só fala com o disco pelo preload (`window.so.settings/library/window`).
- **Abertura:** preset ao abrir = último usado. Se ele só existir nos pacotes extras, a abertura espera os extras por até 1 s e depois cai para um aleatório do pacote base, para não estourar o "abre e reage em < 3 s".
- **`F` = tela cheia** (igual a `F11`), por decisão do usuário, em vez de favoritar como no protótipo (ver DIVERGENCIAS). Favoritar continua como comando (`library.favorite`), sem atalho global por enquanto.
- **Rotação por coleção:** `collection.play` liga a rotação com `order: 'collection'`, e o intervalo em vigor passa a ser o da coleção, sem sobrescrever o intervalo geral.

## 2026-11-08 — Checagem de segurança de dependências
- **Decisão:** toda dependência nova ou versão nova passa por uma checagem rápida no momento em que entra, registrada em [docs/dependencias.md](docs/dependencias.md): licença, versão publicada há **14 dias ou mais**, install scripts, proveniência (`dist.attestations`), dependências diretas e `npm audit`. Regra em CONTEXT, AGENTS e na skill `executar-task`.
- **Por quê:** é o jeito barato de pegar os riscos mais comuns de cadeia de suprimentos (versão sequestrada, install script novo, licença incompatível) sem auditoria pesada, e deixa registrado o que foi checado. Pedido do usuário.
- **Primeiro efeito:** o Preact entrou na 11.0.2, não na `latest` 11.2.0 (2 dias). A checagem retroativa achou `electron@45.2.3` e `vite@8.3.6` com menos de 14 dias; ficaram como estão até o usuário decidir.
- **Limite conhecido:** `npm audit signatures` não funciona no container da nuvem (falha ao baixar as chaves); a proveniência é lida pelo `npm view`.

## 2026-11-08 — Spec 009: Palco, faixa de controle e assinatura
- **Arrasto da janela só por uma faixa de 40 px no topo** (invisível, recuada 6 px das bordas), escolha do usuário. Na spec 004 o visual inteiro era área de arrasto, mas no Windows a região `-webkit-app-region: drag` engole o `mousemove`, e a faixa de controle não conseguiria aparecer ao mexer o mouse em modo janela. A faixa no topo mantém o encaixe nativo do Windows (Aero Snap, duplo clique maximiza). **Descartado:** arrasto por JS em qualquer lugar (perde o encaixe nativo e é mais código).
- **Cursor:** some junto com a faixa (2,5 s parado), também em modo janela, como no protótipo; o temporizador próprio de 3 s da spec 004 saiu.
- **Fontes embutidas:** Space Grotesk e JetBrains Mono via `@fontsource` (OFL-1.1, escolha do usuário), só os pesos usados. O renderer usa `build.assetsInlineLimit: 0`, porque o Vite embutia as fontes pequenas como `data:` e a CSP (`default-src 'self'`) as bloqueava. A tipografia final continua em aberto (TASKS); trocar é mudar dois imports.
- **Ícones:** 13 SVGs do Lucide copiados para `ui/icons.tsx` (ISC), sem pacote. **Descartado:** `lucide-preact` (dependência a mais para poucos ícones).
- **Tokens:** `ui/theme.css` é cópia de `so-v3-base.css` (versão `1794154301-3f85`) sem a barra do protótipo; ao sincronizar o design, conferir se precisa acompanhar.
- **Assinaturas de eventos com `useLayoutEffect`:** o primeiro preset e o resultado da captura chegam logo depois da montagem; com `useEffect` a UI perdia esses eventos (visto no teste com Chromium headless).
- **Captura com "Tentar de novo":** a captura saiu da abertura bloqueante. O app abre, desenha e depois pede a captura; se ela for recusada (ou a track terminar), o Core passa ao estado `denied` e o Palco mostra o cartão. Sem som (aviso visível) ou sem captura, a rotação congela a contagem.
- **HUD de depuração** escondido por padrão; `Ctrl+Shift+D` mostra e esconde. Erro fatal na abertura continua aparecendo nele.
- **Botões das próximas specs** (Biblioteca, busca, Ajustes) e a alça da borda aparecem desabilitados, com "em breve" no `title`, até as specs 010/011.
- **Teste visual na nuvem:** a página compilada roda no Chromium headless (Playwright) com `window.so` e `getDisplayMedia` simulados (oscilador ou recusa). Serve para layout e estados; áudio real e fps continuam só no Windows.

## 2026-11-08 — Spec 010: busca rápida e Biblioteca
- **Mesmo índice nas duas portas:** `ui/library-data.ts` filtra por trecho do nome completo (autor + título), sem diferenciar maiúsculas; ocultos nunca aparecem na busca, na Biblioteca, no aleatório nem na rotação (o filtro está no `PresetLibrary`, desde a 008).
- **`Esc` saiu do processo main:** fecha o que estiver aberto (menu → busca do campo → coleção → gaveta) e, sem nada aberto, sai da tela cheia. Antes o main engolia o `Esc` em tela cheia e a gaveta não fecharia. `L` alterna a Biblioteca; `/` abre a busca fora de campos de texto; `Ctrl+K` abre e fecha a busca de qualquer lugar.
- **Foco na abertura com `useLayoutEffect`** e a classe do body aplicada pelo próprio componente: com `setTimeout`, o que se digitava logo depois do `Ctrl+K` se perdia (pego no teste headless).
- **Miniaturas provisórias:** gradiente com matiz estável por nome (hash), sem capturar quadro. A miniatura real (P1 da spec) fica para depois: renderizar cada preset fora da tela custa GPU e não pode atrapalhar o render.
- **Reordenar coleção** por arrastar (HTML5 drag-and-drop) com a alça; remover com o `x` da linha.
- **"Nova coleção" também no submenu "Adicionar à coleção"**, para não obrigar a ir à aba Coleções antes.

## 2026-11-08 — Transições: tipo escolhido sobrescrevendo o BlendPattern em tempo de execução
- **Contexto:** o usuário quer a troca manual também com transição e quer escolher entre corte seco e tipos de transição ("playground" ao vivo). Spec [013](docs/specs/013-transicoes.md).
- **Decisão (do usuário):** expor os 4 padrões que o Butterchurn 2.6.7 já tem (crossfade, varredura, plasma, radial) mais Corte seco e Aleatório, separados para troca manual e automática. O tipo é forçado **em tempo de execução**, envolvendo `visualizer.renderer.blendPattern.createBlendPattern`: troca o `Math.random` só na chamada que sorteia o tipo, ou preenche a malha de crossfade. Sem patch no pacote e sem dependência nova; se a estrutura interna mudar, o app volta ao sorteio do motor.
- **Padrão novo da troca manual:** Aleatório, 1 s (antes: corte seco, como no protótipo). Quem já tinha 0 s salvo continua com corte seco.
- **Descartado:** `patch-package` no `blendPattern.js` (primeiro degrau da escada "Butterchurn como dependência fixada": mais robusto, mas dependência e patch a manter); efeitos próprios por cima do canvas no P0 (ficam para uma spec "Efeitos de transição").
- **Risco:** depende de nomes internos do bundle 2.6.7; o spike 006 (Butterchurn 3) precisa refazer a ligação.

## 2026-11-08 — Spec 013: transições implementadas
- **Respostas do usuário às perguntas da spec:** `+`/`−`/`0` (ganho) ficam como atalhos **permanentes**, também depois dos Ajustes rápidos (a 011 tira só `[`/`]`); o tipo da troca automática **não ganha tecla**, só Ajustes rápidos (011) e, até lá, o `settings.json`.
- **Estado:** `settings.blend = { manual: {type, seconds}, auto: {type, seconds} }`, tempo de 0,1 a 10 s. Com Corte seco o tempo fica guardado, para `B` voltar a misturar com o mesmo tempo. O formato antigo (`manualSeconds`/`autoSeconds`) é migrado na leitura, em `sanitizeSettings`.
- **Shift = corte seco** entra como argumento `cut: true` em `preset.next/previous/random`, e não como um comando novo. O evento `presetChanged` passa a levar `blendType`.
- **Sobrescrita na instância:** `visualizer.renderer.blendPattern.createBlendPattern` é trocado só naquele objeto (não no protótipo da classe). No crossfade, a malha é preenchida até `(mesh_width+1)×(mesh_height+1)`, recalculado a cada troca. Se a estrutura não existir, `blendTypesAvailable = false`, o console avisa e o toast de `B` diz "indisponível: sorteio do motor".
- **Efeito da migração no PC do usuário:** o `settings.json` salvo pela 008/009 tem `manualSeconds: 0`, então a troca manual abre em **Corte seco** (critério 9). O padrão novo, Aleatório 1 s, só vale para instalação nova; com o usuário é só apertar `B`.

## 2026-11-08 — Design f126: spec 014 e controles visuais na 011
- **Divisão (decisão do usuário):** o comportamento do texto sobre o visual (preferências, Modo limpo `T`, `eye-off`) e os controles da janela ficam na spec nova [014](docs/specs/014-texto-sobre-visual-janela.md) (#34). A 011 só desenha os controles, junto com os seletores de tipo da 013. É o mesmo padrão da 013: comportamento antes, UI na 011. **Descartado:** pôr tudo na 011, que passaria de ~150 linhas e viraria um PR único grande.
- **Toasts de resposta a tecla não são "importantes"** (decisão do usuário, igual ao protótipo): com "Só importantes" ou com o Modo limpo, ganho, rotação, transição e favoritos não mostram toast. A confirmação do próprio Modo limpo sempre aparece.
- **Modo limpo salvo** em `settings.overlayText.clean`, porque o protótipo não diz se ele volta ao reabrir. Faz sentido para quem deixa a tela limpa como padrão.
- **Arrasto:** a faixa de 40 px termina antes da zona dos controles (`right: 166px`), porque a região de arrasto engole o `mousemove` no Windows. O design diz "arrastar pelo visual"; a divergência está em DIVERGENCIAS.

## 2026-11-08 — Spec 015: expressividade no lugar do ganho em `+`/`−`
- **Problema observado pelo usuário:** subir o ganho tem efeito só por alguns segundos. **Causa:** o Butterchurn entrega aos presets `bass = imm / longAvg` (média longa de ~4 s), então o ganho entra no numerador e no denominador ao mesmo tempo.
- **Decisão (do usuário, depois do spike no Windows):** `+`/`−`/`0` passam a controlar a **Expressividade** (−3…+3), com dois controles de "playground": **Caráter** (`X`: Contraste / Energia / Nervo) e **Memória** (`Shift+X`: Curta / Longa / Fixa). O ganho sai do teclado e fica só nos Ajustes rápidos e nas Configurações. Isso **reverte** a resposta da spec 013 ("`+`/`−`/`0` ganho permanente").
- **Como:** `renderer.audioLevels.updateAudioLevels` envolvido na instância (sem patch), reescrevendo `val`/`att` depois do original, com a saída limitada a 0–4. Mesmo risco da 013: depende de nomes internos da 2.6.7, e o spike 006 precisa refazer a ligação.
- **Nomes:** "curva A/B/C" e "adaptação" do spike não diziam nada a quem toca; viraram Caráter e Memória, e o toast explica cada opção. Valor salvo e global; por preset fica para P2.
- **Descartado:** offset de beat sozinho (sobe a base, mas não muda o contraste); manter o ganho no teclado em `Shift+↑`/`↓` (o usuário preferiu só nos Ajustes, já que o efeito some).

## 2026-11-08 — Queda do driver de vídeo: vazamento de shaders, log e 60 fps por padrão
- **Ocorrência:** o build do spike 015, aberto por muito tempo junto com outros programas, travou e fechou, e os monitores piscaram (sinal típico de reset do driver de vídeo, TDR). A causa exata não foi confirmada: o app não registrava nada.
- **Vazamento achado no motor:** a cada `loadPreset`, o Butterchurn 2.6.7 cria programas WebGL novos para warp e comp e nunca apaga os antigos (o bundle tem 15 `createProgram` e 1 `deleteProgram`). Com rotação de 30 s, são ~240 programas por hora presos à GPU até o coletor de lixo passar. **Correção** em `engine-fixes.ts`, sem patch: os 4 objetos de shader apagam o próprio programa antigo depois de criar o novo. No headless, os programas vivos ficaram constantes em 20 trocas (antes: +2 por troca).
- **Resiliência:** a perda do contexto WebGL recarrega a página em 1,5 s (os ajustes já estão salvos); a queda do renderer recarrega a janela; a queda do processo da GPU fica registrada.
- **Log em arquivo** (`userData/logs/sonic-obsidian.log`, rotação em 1 MB, `Ctrl+Shift+L` abre a pasta): abertura, quedas, contexto perdido, janela oculta/visível e memória por processo a cada 5 min, para achar vazamentos em sessões longas. O HUD mostra a memória JS.
- **Limite de fps padrão = 60** (decisão do usuário), configurável: `'monitor'` gravado até a versão 1 do `settings.json` migra uma vez para 60. Antes, o padrão seguia o monitor (180 Hz na máquina principal) e mantinha a GPU no máximo o tempo todo.
- **NaN:** a expressividade agora converte NaN e infinito em neutro (`Math.min`/`Math.max` deixam NaN passar).
- **Descartado:** `disable-gpu-process-crash-limit` (esconderia quedas repetidas); pausar o render manualmente quando a janela perde o foco (o Chromium já pausa quando ela fica oculta, e o log vai mostrar se isso acontece).

## 2026-11-08 — Spec 014 e foco dos botões da faixa
- **Avisos e Modo limpo** ficam numa política única em `ui/toast.ts` (`setToastPolicy`), com `showToast(texto, ms, { important, force })`. *Nenhum* esconde até os importantes; a confirmação do Modo limpo usa `force`. Painéis de estado não passam por aí.
- **Assinatura na abertura:** com "Só quando eu troco", a primeira assinatura (origem `startup`) aparece, porque só a rotação troca em silêncio.
- **Foco depois do clique:** um clique com o mouse em botões da faixa, dos controles da janela ou da alça tira o foco (`blur` quando `click.detail > 0`). Sem isso, a próxima tecla global mostrava o anel de foco (a estrela parecia marcada no preset seguinte) e o `Espaço` acionava o botão em vez de sortear. Pelo teclado (`Tab`), o foco continua. **Descartado:** tirar o `:focus-visible` dos botões (quebra a navegação por teclado).

## 2026-11-08 — README público e organização para a abertura
- **Decisão:** o `README.md` passa a ser a vitrine pública, **em inglês**, com tradução completa em `README.pt-BR.md` (decisão do usuário para a abertura: inglês principal, pt-BR secundário). Leva lockup, banner, prints reais da interface, galeria de presets com crédito, recursos, atalhos, privacidade, desenvolvimento, arquitetura em Mermaid, roadmap e créditos. O resto da documentação continua em português, como manda o CONTEXT.
- **Organização sem mover nada:** índice novo em `docs/README.md`; marca em `docs/brand/` (SVGs do *The Core* tirados do Design System, PNGs de lockup gerados da mesma construção); imagens em `docs/media/` com origem e crédito de cada uma. Nenhum arquivo existente mudou de lugar, porque skills e outros agentes dependem dos caminhos atuais.
- **Imagens:** só capturas reais (Butterchurn ou o app em Chromium headless com áudio simulado), nunca imagem gerada. Os prints da interface envelhecem a cada spec de UI; o passo a passo para refazê-los está em `docs/media/README.md`.
- **Licença:** o README declara o estado atual (proprietária) e a intenção de abrir sob MIT; o `LICENSE` não mudou.
- **Descartado:** README só em português (a abertura mira público internacional); mover specs/pesquisa para outra estrutura de pastas (quebraria links de skills e sessões em andamento); templates de issue/PR agora (o fluxo atual cria issues pelas skills; fica para a abertura).

## 2026-11-08 — Microinterações: o que entra e quando
- **Contexto:** a versão `1794175739-7509` do design marca as 23 microinterações (M01–M23) como aprovadas e usa o Palco integrado como implementação de referência. Faltava dizer em que ordem entram no app.
- **Decisão (do usuário):** M04, M13, M14, M15, M16 e M19 entram no PR 1 da spec 011 (Ajustes rápidos), porque mexem nos componentes que esse PR já toca. M10 entra no PR 2 (Configurações). M01–M03, M05–M08, M12 e M22 entram num PR curto de "microinterações da faixa" logo depois da 011. M09, M17, M20, M21 e M23 esperam a feature que lhes dá sentido (tap tempo, copiar, Rack, soltar arquivos, BPM: Fases 3–4). M11 já é assim (busca sem animação).
- **M18 (silêncio):** o painel "Sem áudio" continua aparecendo depois de **10 s** (spec 005), não de 1,2 s como no design, para que as pausas entre faixas não mostrem o painel. Do M18 entram o fade de 220 ms e o medidor apagando em cascata. Registrado em DIVERGENCIAS.
- **Descartado:** tudo num PR só (ficaria grande e misturaria a faixa com a 011); deixar a faixa para depois da 012.

## 2026-11-08 — Spec 011, PR 1: Ajustes rápidos
- **Toast único de 4 s (M13):** todo toast passa a viver 4 s, pausa com o mouse em cima e troca o texto no lugar. Antes eram 1,5 s nas teclas, 2,4 s em `X` e 2,6 s na Biblioteca e na busca. `showToast` perdeu o parâmetro de duração. **Descartado:** manter durações por origem, que o design 7509 unificou.
- **`[` e `]` saem;** `ROTATION_STEPS_S` vira a lista dos Ajustes (15/30/45/90 s). Um intervalo salvo fora dela (10, 60, 120 s) aparece como opção a mais, para não ser trocado sem querer.
- **Esc nos Ajustes** fecha o painel mesmo com o foco num slider ou seletor. Teclas globais com o foco no painel ficam desligadas, como na Biblioteca: as setas são do slider.
- **O visual a 40%** com o painel aberto é aplicado no `<canvas>` (opacidade via CSS), sem tocar no render.

## 2026-11-08 — Licença MIT antecipada e arquivos de comunidade
- **Decisão (do usuário):** o código passa a ser **MIT** já, `Copyright (c) 2026 Alexandre Tempel`, com o repo ainda privado. `LICENSE`, `package.json` (`"license": "MIT"`), READMEs e CONTEXT atualizados. Isso antecipa parte do checklist "no dia" da spec 016 (PR #42): a troca do `LICENSE`, a seção de licença do README e os arquivos de comunidade (`CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, templates de issue — bug, ideia, crédito de preset — e de PR). Responde também à pergunta em aberto da 016 sobre quem assina o copyright: nome pessoal.
- **Por quê:** a licença já estava decidida; com ela e os arquivos de comunidade prontos antes, a abertura vira só tornar o repo público, e os templates podem ser testados enquanto ele ainda é privado.
- **Contato:** sem e-mail público. Segurança e conduta vão pelo relato privado de vulnerabilidade do GitHub (*Security → Report a vulnerability*), que precisa estar ligado nas configurações.
- **Configurações do repo** (descrição em inglês, tópicos, merge só por squash com título do PR, apagar branch após o merge, Projects desligado, Dependabot, prévia social `docs/media/social-preview.jpg`): aprovadas pelo usuário, aplicadas pela interface do GitHub, porque o proxy da sessão na nuvem não permite gravar configurações pela API.
- **Repo público (2026-11-08, decisão do usuário):** aberto no mesmo dia, antes das releases e da landing (specs 016/017), que seguem como próximos passos. Até a primeira release, o README manda compilar a partir do código.
- **Descartado:** esperar a abertura para trocar a licença (era a recomendação; o usuário preferiu adiantar); texto integral do Contributor Covenant (adotado por link, com resumo e forma de contato).

## 2026-11-08 — Abertura: GitHub Pages e releases por tag
- **Decisão:** na abertura do repo (sem data; quando o usuário decidir), o projeto passa a MIT, a landing page fica no **GitHub Pages** (`atempel.github.io/sonic-obsidian`, `/pt/` para português) e o app é distribuído pelo **GitHub Releases**. Uma tag `vX.Y.Z` gera um rascunho de release com instalador, zip portátil e `SHA256SUMS.txt`; o usuário publica à mão. Os arquivos têm nome **sem versão**, para a landing usar o link fixo `releases/latest/download/<arquivo>`. Specs [016](docs/specs/016-releases-abertura.md) e [017](docs/specs/017-landing-github-pages.md).
- **Por quê:** o usuário já publicou landings no GitHub Pages; tudo (código, releases, site) fica num lugar só e sem custo. Como o Pages gratuito só publica de repo público, o site só vai ao ar junto com a abertura; o workflow de Pages fica pronto antes, com guarda para pular enquanto o repo for privado.
- **Landing:** o protótipo é o canvas do Claude Design (EN + PT-BR, responsivo, demo ao vivo com Butterchurn, aviso de fotossensibilidade). O site final não usa CDN nem Google Fonts: motor, presets e fontes são servidos do próprio site, coerente com a promessa de privacidade.
- **Atualização (mesmo dia):** o repo abriu antes, com MIT e arquivos de comunidade ([#43](https://github.com/atempel/sonic-obsidian/pull/43), entrada acima). Das specs 016/017 sobram o pipeline de release, a landing e ligar o Pages.
- **Fixado com o usuário:** nome do repo `atempel/sonic-obsidian` e `appId` `dev.atempel.sonic-obsidian` não mudam na abertura; o MIT sai como `Copyright (c) 2026 Alexandre Tempel`.
- **Descartado:** Cloudflare (Pages está em modo de manutenção, a recomendação atual é Workers com arquivos estáticos). Ganharia prévia por PR, cabeçalhos HTTP, analytics sem cookies e publicação com o repo ainda privado; reavaliar se algum desses virar necessidade. Também descartados: assinatura de código e Microsoft Store por ora (SmartScreen avisa; a landing explica).

## 2026-11-08 — Ícone do app na barra de tarefas
- **Pedido do usuário:** o logo do app na barra de tarefas do Windows.
- **Como:** `resources/icon.ico` gerado de `docs/brand/app-icon.svg` (9 tamanhos, 16–256 px), passado ao `BrowserWindow` (`icon`) e ao `win.icon` do electron-builder, mais `app.setAppUserModelId` com o `appId`, para o Windows agrupar a janela com o ícone certo.
- **`.exe` com o ícone** (decisão do usuário): `signAndEditExecutable: true`, para o electron-builder editar o executável (rcedit) e o ícone aparecer também no Explorer e no atalho fixado. Sem certificado, nada é assinado. Se o CI falhar baixando o `winCodeSign`, a volta é desligar de novo.
- **Descartado:** dependência nova para gerar o `.ico` (Chromium e ImageMagick já estão no ambiente).

## 2026-11-08 — Spec 011, PR 2: Configurações
- **Ganho padrão × ganho em vigor:** `settings.gainDefaultDb` é o ganho ao abrir (Configurações › Captura); `gainDb` é o ganho mexido nos Ajustes rápidos durante a música e **volta ao padrão a cada abertura**, como no protótipo ("Aplicado ao abrir. Durante a música, use os Ajustes rápidos."). Na migração, o `gainDefaultDb` nasce do `gainDb` salvo, então ninguém perde o ganho que usava. **Descartado:** manter o ganho dos Ajustes entre aberturas (seriam dois controles para a mesma coisa).
- **Renderização na hora:** malha por `setInternalMeshSize`, FXAA por `setOutputAA`, escala de pixels, texturas e tamanho do canvas por `setRendererSize(w, h, {pixelRatio, textureRatio})`, com o canvas menor esticado pelo CSS. O pacote de imagens extras é carregado sob demanda (import dinâmico) e só sai na próxima abertura. FXAA passa a vir ligado por padrão, como no protótipo.
- **Arquivos de coleções** pelo diálogo nativo no main (`collections:export`/`collections:import`, limite de 2 MB); o renderer só passa texto. Importar substitui coleções de mesmo id e acrescenta as novas.
- **Links do Sobre** abrem no navegador por `system:openLink` (só `https://`), e toda janela nova é negada (`setWindowOpenHandler`).
- **Fora deste PR:** regravar teclas (P1), Telas e Integrações (Fases 3–5) e as opções de desempenho da spec 012.

## 2026-11-09 — Landing (spec 017): porte e desvios do protótipo
- **Porte:** `site/` gerado uma vez a partir de `docs/design/landing/prototype/Main(PT).dc.html` (versão `1794165992-cb8e`): marcação do canvas mantida, `{{ }}`/`sc-if`/`sc-for`/`ref` viraram atributos `data-text`/`data-if`/`data-ref`/`data-act` e um `<template>` para a Biblioteca; a classe `Component` virou `site/assets/stage.js` (mesmo palco, faixa sintetizada, espelhos, portão de reduced-motion). Sem build; `site/vendor/` vem de `npm run site:vendor`. `og.png` renderizado do `SocialCard.dc.html`.
- **Desvios de texto (de propósito, para a página pública não prometer o que o app ainda não faz):** cartão do instalador sem "abrir com o Windows" e "atualizações automáticas" (são P1 da spec 016); portátil sem "configurações junto do executável" (o app grava no `userData`); cartão do winget marcado "SOON / EM BREVE", sem botão Copiar (publicação no winget é P1 da 016). Quando essas coisas existirem, voltar ao texto do canvas.
- **Release:** versão, data e tamanhos vêm de `api.github.com/.../releases/latest`; sem release publicada (hoje) mostram "Latest release"/"—" e os botões de download dão 404 até a spec 016 publicar a primeira.
- **CI:** `build-windows.yml` ignora `site/**` e `docs/**`. Se algum dia esse check virar obrigatório na proteção de branch, PR só de docs/site ficará esperando — trocar por filtro dentro do job.

## 2026-11-08 — Spec 012: setup, diagnóstico e desempenho por preset
- **Um PR só** (decisão do usuário).
- **Flags de teste em arquivo** (decisão do usuário; o usuário não roda o app pela linha de comando): `test-flags.json` na pasta de dados do app (a pasta acima de `logs/`, que `Ctrl+Shift+L` abre), com `{"captureFail": true}` (a primeira tentativa de captura falha como se o Windows recusasse; "Tentar de novo" é real) e/ou `{"noWebgl2": true}` (abre direto no diagnóstico de WebGL 2). Só esses dois booleanos; arquivo ausente ou inválido não faz nada; a flag ativa aparece no log. **Descartado:** teclas de teste no HUD.
- **Aviso de silêncio:** um texto só, o do Setup ("Nenhum som chegando…", decisão do usuário), com "Testar captura" (3 s de medidor ao vivo, "sinal"/"sem sinal"). Continua aparecendo aos 10 s (DIVERGENCIAS M18); `Esc` fecha até o próximo silêncio de 10 s.
- **Boas-vindas uma vez para todos** (decisão do usuário): `settings.welcomeSeen`. Quem já usa o app vê o cartão uma vez.
- **Checklist real da captura:** saída padrão (lista de dispositivos do Chromium; se a captura funcionar, ela existe), permissão (`getDisplayMedia`), formato (taxa e canais da track) e sinal (até 3 s de som antes do ganho). Sem som, a captura conta como funcionando e o item de sinal fica "Pendente". "Copiar diagnóstico" vai pelo main (`clipboard`), com versão, data e cada item.
- **Desempenho por preset:** fps médio de 5 s, 1 s depois do fim do blend, só com a janela visível, guardado em `library.json` (`presetFps`). "Pular presets lentos" ligado = **avisar** na faixa ("<N> fps · preset pesado" + "Pular e ocultar"); o app não oculta nada sozinho, porque uma queda passageira (outro programa pesado aberto) esconderia presets bons. O mínimo nunca passa do limite de fps − 2 (com limite 30 e mínimo 30, nada seria pesado por definição). Restaurar um oculto por desempenho apaga a medida, para medir de novo.

## 2026-11-09 — Landing: movimento da v3 e música licenciada em espera (spec 019)
- **Decisão:** o refino da landing reaproveita o sistema de movimento da v3 (tokens, regras e M02–M08/M10/M12), sem animação decorativa nova; a entrada das seções ao rolar segue a regra da M01 (uma vez, 6 px, degrau de 20 ms). No movimento reduzido vale o doc de microinterações (fades ≤ 120 ms), não o `so-v3-base.css`, que zera tudo.
- **Música (atualizado no mesmo dia):** o usuário confirmou nos termos do Uppbeat que conteúdo de site é permitido; ficam proibidos redistribuir os arquivos como avulsos e o conteúdo só para ouvir. A demo da landing passa a tocar '24 Hrs In Tokyo' (Yawnathan) e 'Space Dancers' (2050) em sequência, sincronizando o visual (não é conteúdo só para ouvir), com crédito no console e nos créditos. Como o repo é público e MIT, os arquivos ficam **criptografados** em `site-media/*.enc` e só o deploy do Pages decifra, com o segredo `SITE_AUDIO_KEY`; o artifact de PR não leva as músicas. Descartado: o MP3 em claro no git (seria oferecer o arquivo para download e ficaria para sempre no histórico) e outro host (mais uma conta e mais um ponto de falha). Limite conhecido: quem visita o site ainda pode salvar o áudio pela aba Network; isso vale para qualquer áudio na web e não é oferecer download.

## 2026-11-09 — Spec 020: painel de atalhos e lista única
- **Lista única** em `src/renderer/src/ui/shortcuts.ts`: grupos de atalhos, grupos "Agora" e comandos da busca. A tabela das Configurações, o painel `?` e a busca leem dela; tecla nova no `keydown` entra também nessa lista. **Descartado:** manter a tabela local das Configurações e copiar para o painel (já havia três cópias divergentes).
- **Painel fora do `core.state.overlay`:** é um estado de interface à parte (`ShortcutsPanel.tsx`), para abrir por cima da Biblioteca sem fechá-la (grupo "Agora · Biblioteca"). A busca e os Ajustes rápidos fecham ao abrir o painel, e vice-versa. **Descartado:** um overlay `shortcuts` no Core (fecharia a Biblioteca, e o painel não é ação que o MCP precise).
- **Comandos da busca executam as mesmas funções das teclas** (`setActionRunner` em `main.ts`), com os mesmos toasts.
- **Do usuário:** F continua sendo tela cheia; o grupo Diagnóstico entra sem o F12; os comandos aparecem só na aba Todos, abaixo dos presets.

## 2026-11-09 — Passagem de manutenção: tempos da abertura, CI e registros
- **Abertura lenta:** o log do usuário só tinha o `app ready` ("abriu") de cada abertura, nenhuma etapa depois disso. Agora o main grava uma linha `abertura (ms desde o processo): …` com as etapas `main.js`, `pronto`, `janela`, `página carregada`, `renderer`, `ajustes lidos`, `motor`, `primeiro preset`, `primeiro quadro` e `captura` (os pacotes extras entram se chegarem antes). As marcas do renderer vão por `window.so.mark` (só nomes conhecidos; o main carimba a hora na chegada). Primeiro medir, depois corrigir a etapa que cresceu. **Descartado:** otimizar às cegas (ex.: adiar os pacotes extras) sem saber qual etapa está lenta.
- **CI:** o `push` do `build-windows.yml` passa a valer só para o `main`. Branches de trabalho buildam pelo PR, uma vez só.
- **Dependências:** `electron`/`vite` mantidos até completarem 14 dias; `minimatch` aceito por ser só de empacotamento (detalhes em `docs/dependencias.md`).
- **Segurança da janela, conferida sem mudanças:** `contextIsolation`, `sandbox` e `nodeIntegration: false`, preload com API estreita, CSP `default-src 'self'`, janelas novas negadas. O `'unsafe-eval'` da CSP continua necessário, porque os presets do `butterchurn-presets` são JS (o caminho WASM é o spike 006).

## 2026-11-09 — Primeira release: v0.5.0 e versão pelo roadmap
- **Regra (pedido do usuário):** a 1.0 é o app com tudo o que o PRD planeja hoje (Fases 0–5 e abertura). A versão sai da fração do roadmap entregue, com peso por prioridade (P0 = 3, P1 = 2, P2 = 1):
  - Fase 1 (4 × P0): 12 de 12.
  - Fase 2 (5 P0, 2 P1, 1 P2): 20 de 20.
  - Fase 3: 0 de 15.
  - Fase 4: 0 de 14.
  - Fase 5: ~0,7 de 7 (ícone e instalador, da linha "Iniciar com o Windows, instalador, ícone").
  - Abertura (landing e releases, 2 × P0): 6 de 6.
  - Total: ≈ 39 de 74, cerca de 52%, logo **0.5.0**. Contar só as fases dá o mesmo (0, 1 e 2 de 0–5 = 3/6).
- **Daqui para frente:** cada fase concluída sobe o *minor* conforme a mesma conta. Correções sobem o *patch*. *Pre-release* (`-beta.N`) só quando o usuário pedir.
- **Release como rascunho:** a tag cria o rascunho, e o usuário testa o instalador e o zip antes do *Publish*. Isso cobre o fato de os builds de #53 e #56 ainda não terem sido testados no Windows.
- **Ensaio em PR:** o `release.yml` também roda em PR que mexe no empacotamento. Nesse caso só builda e sobe os três arquivos como artifact, para testar o instalador antes de existir tag.
- **Descartado:** 0.1.0 (não reflete o que já existe); `0.x-beta` (o link `releases/latest/download` ignora pré-releases e a landing continuaria dando 404).
- **Atualização (mesmo dia):** a sessão na nuvem não consegue enviar tags (o push de `v0.5.0` foi recusado). O `release.yml` ganhou um disparo manual com `version`: ele faz a mesma checagem e o mesmo build e cria o rascunho apontando para o commit disparado (`--target`). A tag nasce quando o usuário publica. O push de tag continua valendo para quem tiver git local.

## 2026-11-09 — Abertura lenta e memória da GPU: o que o log da v0.5.0 mostrou
- **Abertura:** são duas aberturas da v0.5.0 no Windows do usuário.
  - **Primeira** (logo depois de instalar): `main.js` só começou a rodar 8,3 s depois de o processo nascer. Do `main.js` em diante, o app levou o mesmo ~1 s de sempre.
  - **Segunda:** `main.js` aos 69 ms, janela aos 535 ms, primeiro quadro aos **1,09 s**. A captura fica pronta aos 2,7 s, sem bloquear o visual.
  - **Conclusão:** a lentidão vem de antes do código do app. É o Windows (Defender/SmartScreen) examinando um `.exe` novo e sem assinatura na primeira execução. Como o usuário sempre testa um build novo, todo teste caía na primeira abertura, o que explica "ficou mais lenta há algumas builds".
  - **Fica assim:** nada a otimizar no código por ora. Assinar o código continua fora de escopo (spec 016).
  - **A conferir:** se a terceira abertura também ficar em ~1 s, o item fecha. A suíte de performance no CI deve medir a abertura "quente" e a "fria" separadamente.
- **Memória da GPU:** sessão de ~40 min com o app visível (16:47–17:27), memória a cada 5 min.
  - GPU oscilou entre 158 e 200 MB, sem tendência de alta.
  - Página oscilou entre 310 e 444 MB e cai quando o GC age.
  - Browser estável em ~140 MB.
  - **Conclusão:** o vazamento de shaders (DECISIONS 2026-11-08) não voltou.
- **Bug achado no mesmo log:** "preset pesado: Flexi - predator-prey-spirals a 6.7 fps" saiu 2 ms depois de a janela voltar a ficar visível. Com a janela oculta, o `requestAnimationFrame` para, então a medida de 5 s contava o tempo parado como quadros lentos. **Correção:** a medida é descartada quando a janela fica oculta ou quando passam mais de 500 ms entre dois quadros. Uma medida errada já gravada some ao restaurar o preset, ou é sobrescrita na próxima medição.

## 2026-11-09 — Spike 006 aprovado: o app migra para o Butterchurn 3
- **Decisão (do usuário):** o app passa para o Butterchurn `3.0.0-beta.5` com `onlyUseWASM` e uma CSP sem `'unsafe-eval'`. Fecha a "Proposta" de 2026-11-08. Duas specs, um PR cada: [021](docs/specs/021-migracao-butterchurn3.md) (migração) e [022](docs/specs/022-importar-milk.md) (importar `.milk`).
- **Por quê (medido no Windows):**
  - No 2.6.7, um preset com `*_str` malicioso executou JavaScript no app (o título virou "pwned"). No 3.x, nada executa e a página bloqueia `new Function`.
  - O fps é o mesmo (177–180 contra 178–180, no teto do monitor).
  - 472/472 presets carregam. Os 395 atuais estão todos no pacote novo, que traz 77 a mais, então favoritos e coleções não perdem nada.
- **Conversor `.milk`:** roda no processo main (`src/main/milk.ts`), porque o `hlslparser-js` usa `new Function`. Entra texto e sai texto.
  - O `hlslparser-js` troca `a*b*c` por `&&`. Contornos em `src/main/hlsl-fix.ts`: parênteses explícitos no HLSL e nas macros, corpo de volta para o `shader_body`, cópias locais de `uv`/`q`/`texsize`, inicializadores globais movidos para o corpo.
  - Resultado: 463/504 das fontes oficiais linkam (91,9%) e 8/10 fixtures tocam no Windows.
- **A tratar na migração:** um preset trava dentro do WASM ("float unrepresentable") e, em seguida, uma transição falha (`reading 'time'`); o render precisa de `try/catch` e de pular o preset que falha. Seis presets novos têm nome só numérico ("27", "269"), sem crédito do autor no nome.
- **Descartado:**
  - ficar no 2.6.7 e bloquear presets externos (travaria importar `.milk`, o Estúdio e o MCP);
  - converter no renderer (exigiria `'unsafe-eval'`);
  - recompilar o `hlslparser` em C++ para WASM (exige toolchain Emscripten; os contornos chegaram a 92%).

## 2026-11-09 — Spec 021: migração para o Butterchurn 3
- **Preset que trava:** o render tem `try/catch`. Três erros em 1 s pulam o preset até o app fechar: ele sai do "próximo" e do "aleatório", com um toast e uma linha no log, e nada é gravado. **Descartado:** ocultar de vez como em "Ocultos por desempenho". Uma falha pode depender do áudio ou do driver, e esconder para sempre um preset bom seria pior do que tentar de novo na próxima abertura.
- **Carregar preset é assíncrono no 3.x:** os pedidos entram numa fila, e um pedido já superado por outro mais novo é descartado antes de compilar. Sem isso, um preset lento terminaria depois de um mais novo e tomaria a tela.
- **Landing continua no 2.6.7** (aliases `butterchurn-v2-site` e `butterchurn-presets-v2-site`, só como dependência de desenvolvimento). Ela só toca os presets embutidos, não carrega preset de fora. Migrar a landing para o 3.x fica para outra tarefa (a API do 3.x é assíncrona e a saída usa um canvas 2D).

## 2026-11-10 — Spec 022: importar .milk
- **Do usuário:** nome igual a um preset que já está na biblioteca (do pacote ou importado antes) é pulado e avisado, sem renomear (créditos). Limite de 200 arquivos por importação, até 256 KB cada, sem teto total.
- **Validar antes de gravar:** cada preset convertido é carregado num visualizador de 64×64 fora da tela (o mesmo motor, `onlyUseWASM`), que confere se as equações compilam e se os shaders linkam. Só os que passam são gravados. Assim o resumo diz qual shader falhou (`shader comp não compila: 'res' : undeclared identifier`), e o preset atual não é afetado. O visualizador de teste é descartado no fim do lote (`WEBGL_lose_context`). **Descartado:** gravar tudo e descobrir o erro ao tocar (tela preta sem explicação); compilar o GLSL "na mão" fora do motor (repetiria o cabeçalho que o motor monta e quebraria a cada versão).
- **Armazenamento:** `userData/presets/imported/<id>.milk` (fonte, como veio), `<id>.json` (convertido + nome) e `<id>.name`. O id é um hash do nome. Na abertura, os importados entram antes do primeiro preset, para o "último usado" poder ser um deles.
- **Segurança:** o conversor só produz `*_eel` e GLSL, e o motor roda com `onlyUseWASM`. Um `.milk` não tem como trazer JavaScript, e um preset com `*_str` seria recusado de qualquer forma.

## 2026-11-10 — Spec 023: coleções pelo Palco
- **Do usuário:** o botão fica só na faixa, ao lado da estrela, sem atalho. O painel é uma lista com marcação: clicar põe ou tira o preset e o painel continua aberto; "Nova coleção" cria uma com nome, já com o preset. Implementado sem desenho, no estilo do menu "…" da Biblioteca e registrado em DIVERGENCIAS. **Descartado:** só adicionar e fechar (tirar continuaria exigindo a Biblioteca); esperar a sessão de design.

## 2026-11-10 — Fonte "arquivo de áudio" adiada; o próximo passo da Fase 3 é o Estúdio
- **Decisão (do usuário):** o player de arquivo de áudio (escolher/arrastar, com transporte) sai da Fase 3. Volta quando houver uma história que precise dele. A primeira candidata é a **performance sincronizada**: presets programados sobre uma faixa de áudio ([queue/2026-11-10-performance-sincronizada.md](queue/2026-11-10-performance-sincronizada.md)).
- **Por quê:**
  - Nada do que está planejado agora depende de um player. O Estúdio faz a prévia com o áudio do sistema, e a suíte de testes simula o áudio no headless.
  - O player traz peso (decodificação, transporte, troca de fonte, título da faixa) sem um uso concreto.
  - A performance sincronizada vai pedir tempo exato da faixa e marcadores. É melhor desenhar o player para ela do que fazer um mínimo agora e refazer depois.
- **Ordem da Fase 3:** Estúdio agora; microfone (pequeno) depois; SoundCloud continua condicionado ao spike 007.
- **Descartado:**
  - seguir o PRD (arquivo como P0) só porque estava no plano;
  - fazer o microfone antes do Estúdio.
- **Protótipo:** `#srcMenu`, `#trackRow` e a área de soltar que fala de áudio continuam no desenho. No app, a área de soltar segue só com `.milk` (já em DIVERGENCIAS, spec 022).

## 2026-11-10 — Pesquisa de mercado e personas entram no repo
- **Do usuário:** o contexto da pesquisa "Pesquisa de mercado: quem usaria o Sonic Obsidian" (Claude Docs) precisa estar no repositório.
- **Como:** cópia exata, exportada em Markdown, em `docs/research/mercado/`: pesquisa, personas e análise do SYQEL. O original continua no Claude Docs. Para atualizar, exporta-se de novo e o arquivo inteiro é substituído. Única mudança: o nome do autor fica como no LICENSE.
- **Uso:** `planejar-feature` lê as personas, e cada spec diz no cabeçalho qual persona atende.
- **Descartado:**
  - resumir a pesquisa (perderia as fontes e a matriz);
  - só linkar o Claude Docs (agentes na nuvem nem sempre têm o conector).

## 2026-11-10 — Spec 024: troca no beat e segurar vêm antes do Estúdio
- **Do usuário, com base na pesquisa de mercado:** "troca no beat + segurar" atende três personas: DJ de Festa, Streamer de Set e VJ de Clube. O Estúdio atende sobretudo o Criador de Presets. A 024 vem antes, e o Estúdio logo depois.
- **Decisões da spec (do usuário):**
  - **Intervalo em compassos** (4/8/16/32, de 4 batidas cada). Sem batida estável, volta aos segundos.
  - **`Enter` segura** e `R` continua ligando e desligando a rotação (como no SYQEL).
  - **As trocas manuais também esperam a próxima batida** (M23).
- **Técnica:** a detecção é própria, no renderer, sobre o `AnalyserNode` que já existe: fluxo espectral nos graves e autocorrelação, entre 70 e 180 BPM. Assim não entra dependência nova, e o custo fica sob controle (< 0,5 ms por quadro).
- **Descartado:**
  - intervalo em segundos quantizado ao beat (não acompanha a frase musical);
  - `R` como "segurar" (o usuário preferiu separar segurar de desligar a rotação);
  - detectar o primeiro tempo do compasso (downbeat), Ableton Link e MIDI clock, que ficam para quando houver usuários VJ.

## 2026-11-10 — Spec 024: detecção de batida pelo relógio do áudio
- **Problema:** a primeira versão media o fluxo espectral no `AnalyserNode` do silêncio (1024 amostras) a cada quadro. No teste headless (~5 fps) ela errava o BPM (136 em vez de 124): cada quadro só vê os últimos ~21 ms de áudio, e o que cai entre quadros se perde. No Windows isso aconteceria com presets pesados, limite de 30 fps ou quadros longos na troca de preset.
- **Decisão:** um `AnalyserNode` só da detecção, ligado depois do medidor de silêncio (mesmo sinal antes do ganho), com buffer de 32768 amostras (~0,7 s). Cada quadro lê só as amostras novas, pela diferença de `ctx.currentTime`; passa-baixas de 2 polos, energia em células de 10 ms, onset = subida em dB. A rotação e as trocas que esperam a batida contam no relógio do áudio, e um quadro lento pode cruzar mais de uma batida (todas contam). Custo medido: ~0,04–0,1 ms por quadro a 60 fps.
- **Afasta-se da spec** ("sobre o `AnalyserNode` existente"): é um nó a mais do mesmo tipo, sem dependência nova nem mudança no caminho do som.
- **Descartado:** `AudioWorklet` (arquivo de módulo à parte, CSP, mais um caminho de áudio para manter) e aumentar o `fftSize` do medidor de silêncio (mudaria a medida do RMS).
- **Primeira trava:** a contagem em compassos começa na troca seguinte, como a spec já pede para a volta da batida. Assim, a troca nunca muda de unidade no meio de uma contagem.
- **Perda:** sem um onset nas últimas 1,5 batida, a confiança cai; depois de 1 s assim, a batida é dada como perdida (~2–3,5 s no total; critério 3 pede ≤ 4 s). Valores iniciais em `BEAT`, a ajustar com músicas reais.

## 2026-11-10 — Estúdio de presets: corte em duas specs (proposta, aguarda o usuário)
- **Proposta:** 026 = P0 (editar `per_frame_init`/`per_frame`/`per_pixel` com prévia ao vivo no áudio do sistema, compilar com erro legível, salvar como "Meu preset" com crédito "baseado em"); 027 = P1 (abas Básico/Ondas/Formas/Shaders/Código, versões e desfazer, exportar `.milk`, comparar com o original, novo preset, avisos de variável).
- **Armazenamento:** `userData/presets/mine/<id>/` com `preset.json` (preset Butterchurn 3) e `meta.json` (título, autor, `basedOn`). **Por quê:** os presets do pacote já são JSON com `*_eel` e shaders em GLSL, sem `.milk` nem caminho de volta para HLSL. Manter o JSON como fonte editável evita perder os shaders; o `.milk` vira só formato de exportação (P1, com aviso nas cópias do pacote). Isso muda o que o architecture.md §5 diz ("o `.milk` é sempre a fonte"): atualizar quando aprovado.
- **Segurança:** o Estúdio usa a mesma barreira da 022: só `*_eel` (sem `*_str`/`useJS`), 256 KB, `onlyUseWASM`, `<id>` gerado no main, validação no visualizador de teste 64×64 antes de carregar no principal. Dúvida técnica registrada: laço infinito em `while`/`loop` no WASM pode congelar o renderer (spec 026, critério 4).
- **Erros:** vêm do motor, não de um verificador próprio. Em EEL todo nome é variável válida, então `bas_att` não é erro de compilação; o "Você quis dizer?" do protótipo vira aviso na 027.
- **Descartado:** editar presets do pacote no lugar (viola "Remix de …"); usar o `.milk` como fonte para tudo (exigiria conversão reversa de shader); mostrar dois visuais ao mesmo tempo no P0 (custo de GPU; comparação fica na 027).

## 2026-11-10 — Spec 024, revisão 2: detecção recalibrada, adiantamento, Respiro
- **Contexto:** no primeiro teste no Windows, a batida quase não travava e o BPM variava. No log, a trava caía a cada 1–2 s. Um simulador com músicas sintéticas reproduziu o problema:
  - a energia em dB fazia o baixo saindo do sidechain parecer ataque;
  - medir uma nota grave longa em blocos de 10 ms criava uma ondulação periódica, que dava uma trava falsa a 150 BPM no ambiente.
- **Decisão:**
  - energia suavizada (15 Hz), `log1p` e seguidor de pico;
  - checagens de pente ≥ 2,8 e de agudeza ≥ 5;
  - perda depois de 2,5 s;
  - o simulador vira teste no CI (`tests/headless/024-beat-sim.test.cjs`).
  - **Descartado:** biblioteca de beat tracking (dependência e custo) e um `AudioWorklet` (não resolveria a curva de onsets).
- **Sincronia (do usuário):**
  - adiantar 70 ms por padrão, ajustável de 0 a 200 ms;
  - no modo beat, a troca automática mistura no máximo 1 batida.
  - **Descartado:** medir a latência automaticamente, porque não há como saber quando a imagem chega à tela.
- **`Enter` só fica com o controle focado pelo teclado** (`:focus-visible`). Depois de um clique, o foco ficava no botão e o `Enter` repetia o clique, em vez de segurar.
- **Respiro (`Shift+Enter`, do usuário):** "fazer como se não tivesse áudio chegando, pra dar um respiro no visual e depois voltar com o áudio". É feito no ganho que alimenta o Butterchurn; a batida e o silêncio continuam medidos antes dele.
  - **Descartado:** congelar o quadro, porque o usuário quer o preset animando sem áudio.
  - **Descartado:** as teclas `A`, `S`, `D` e `F`, reservadas aos efeitos de vídeo do protótipo.

## 2026-11-10 — Spec 024, revisão 3: o andamento trava e só muda quando outro se confirma
- **Do usuário:** "ao invés de tentar identificar e alterar o valor o tempo inteiro, [...] identificar o BPM e depois deixá-lo seguir. Apenas se em algum momento for detectado um bpm diferente que possa ser atualizado." No log, a confiança caía em viradas e trechos calmos e, a cada nova trava, o BPM saía diferente.
- **Decisão:**
  - travar o andamento e seguir com o volante;
  - corrigir só a fase (e ±3 % de ajuste fino) quando as batidas confirmam;
  - trocar de andamento só depois de ~4 s de outro BPM confirmado, sem contar dobro, metade, 3/2 ou 2/3;
  - soltar só em silêncio (3 s) ou depois de 30 s sem batida.
  - Compassos passam a 1/2/4/8/16, com padrão 4: 16 e 32 eram longos demais (pedido do usuário).
- **Troca no critério 3 da spec:** ambiente depois de uma faixa com batida não volta mais aos segundos. Para o DJ, manter o andamento no break é o comportamento certo.
- **Descartado:** soltar por falta de confiança (era a causa das quedas); tap tempo agora (fica para o P1, se a detecção ainda errar o BPM).

## 2026-11-10 — Spec 026: Estúdio P0 (respostas do usuário e implementação)
- **Do usuário:**
  - o Estúdio é uma **camada em tela cheia** sobre o Palco, com o visual principal na prévia;
  - o nome do autor é **perguntado no primeiro salvamento** e também fica em Configurações › Geral;
  - `bas_att` e afins viram aviso na 027;
  - laço infinito: **teste num Worker com teto de tempo**.
- **Proposta de 2026-11-10 aprovada:** os meus presets guardam o JSON do Butterchurn 3 (`mine/<id>/preset.json` + `meta.json`), não o `.milk`. O architecture.md §5 foi atualizado.
- **Worker:** o `eel-wasm` (o mesmo compilador do motor, agora dependência declarada) compila cada bloco e roda um quadro, com `per_pixel` em cada ponto da malha. Teto de 1 s; um quadro de mais de 250 ms também é recusado. O Worker vem embutido como blob (`?worker&inline` do Vite), e a CSP ganhou `worker-src blob:`. Um arquivo de Worker separado em `file://` foi descartado, porque o Chromium trata a origem como opaca e o comportamento no Electron empacotado seria incerto.
  - **Por quê:** `while` para em ~1 milhão de voltas por chamada, mas `loop(n, …)` não tem teto, e `per_pixel` multiplica pelos pontos da malha. Rodar direto no visualizador principal (ou no de teste, na mesma thread) congelaria a interface sem como interromper.
  - **Descartado:** checagem estática do texto (pega menos casos); instrumentar o WASM gerado (mexe por dentro do motor).
- **Só salva o que compilou.** Ao sair sem salvar, volta o preset de origem; salvo, o meu preset vira o atual (a faixa mostra "baseado em").
- **Crédito:** `splitPresetName` reconhece os meus presets e devolve "<você> · baseado em <título>, por <autor>". Assim a faixa, a Biblioteca, a busca e as Configurações mostram o crédito sem mudar cada tela.
- **Rotação parada no Estúdio:** o loop segura a contagem (como no silêncio) e ignora as batidas, sem mexer no `settings.json`. Um travamento do motor no Estúdio volta ao preset de origem em vez de pular o preset.

## 2026-11-10 — Spec 026: primeiro teste no Windows (valor inválido e seleção de texto)
- **Relato do usuário:** o `while(1)` não congelou (critério 4 ok). Mas, editando `per_frame`, o efeito pareceu travar e não voltou depois de corrigir um erro. Também dava para selecionar qualquer texto da interface.
- **Travamento:** não reproduzido no headless com o mesmo preset. Hipótese: uma versão válida gerava NaN ou infinito (ex.: `log(bass)` no silêncio, `pow(-1, 0.5)`). Esse valor contamina a imagem, que se realimenta, e corrigir o código não a limpa. Para isso, o Worker agora roda com as variáveis reais do preset (valores-base, `q1…q32`, `x`/`y`/`rad`/`ang` por ponto da malha) e por 3 quadros, o último com o áudio em 0. Recusa a versão que deixa `zoom`, `rot`, `warp`, `cx`, `cy`, `dx`, `dy`, `sx`, `sy` ou `decay` inválidos. Divisão por zero no EEL dá 0 e não é problema. **Falta confirmar no Windows** se era essa a causa.
- **Seleção (do usuário):** só o que vale copiar fica selecionável: campos, código dos shaders e mensagens de erro (classe `.selectable`). O resto da interface (`#ui`) não seleciona. **Descartado:** bloquear tudo, porque o erro e o shader são úteis para copiar.

## 2026-11-10 — Tela preta sem aviso: conferir os shaders no visualizador principal
- **Relato do usuário:** "Rovastar + Geiss - Hyperspace - kaleidoscope" e "Rovastar + Geiss - Snapshot Of Space (LSB mix)" ficam com a tela preta no Windows, e o log não registra nada. No Chromium da nuvem (SwiftShader), os dois desenham, inclusive com áudio fraco.
- **Hipótese:** shader que não compila ou não linka na GPU/driver do usuário (no Windows, o ANGLE traduz o GLSL para Direct3D). O Butterchurn não avisa e desenha preto.
- **Decisão:**
  - depois de cada troca, o app confere o link dos shaders `warp`/`comp` do preset no visualizador principal (o mesmo teste da 022, agora em `shaderError`);
  - se falhar, registra a mensagem do driver, pula o preset até o app fechar e mostra um toast;
  - se compilou mas a tela fica toda preta por 3 s com som tocando, só registra "preset preto" (9 pixels lidos logo depois do render, uma vez por segundo, só nesses segundos).
- **Descartado:**
  - ocultar os dois presets à mão (não explica a causa e pode atingir outros);
  - pular também os presets pretos (alguns são escuros de propósito).
- **Causa (log do usuário, 2026-11-11):** `preset preto` nos dois, com os shaders compilados. Os dois só desenham a onda principal em pontos (`wave_dots: 1`, sem formas nem ondas customizadas). O vertex shader da onda principal do Butterchurn 3 (`BasicWaveform`) não escreve `gl_PointSize`, e pela especificação o tamanho fica indefinido: o SwiftShader desenha 1 px, o ANGLE/Direct3D do Windows não desenha nada.
- **Correção:** `fixPointSize` (`engine-fixes.ts`) envolve `WebGL2RenderingContext.prototype.shaderSource` antes de criar o motor. Todo vertex shader GLSL ES 3.00 sem `gl_PointSize` passa a escrever `1.0` no começo do `main`, e fora de `gl.POINTS` o valor é ignorado. Teste: `tests/headless/021-pontos-onda.test.cjs` (texto do shader; a imagem só no Windows).
- **Descartado:**
  - patch no `node_modules` (some a cada `npm install`);
  - aumentar o ponto para N px (o MilkDrop desenha 1 px; muda o visual dos presets).
- **Validado no Windows (2026-11-11):** os dois presets voltaram a desenhar ("os dois presets funcionaram").

## 2026-11-13 — Spec 028 P0: como a Memória semeia e como o silêncio zera (rodada, `agent-decided`)
- **Semente da Memória (Longa/Fixa):** média de `imm` em 2 s seguidos de som, depois do quadro 50 do motor. "Com som" = RMS antes do ganho acima do limiar de silêncio de hoje (−66 dBFS) e `imm` > 0; fora do Respiro. Antes da semente, o preset recebe o motor como está.
  - **Por quê não a `longAvg` do motor, como a spec dizia:** depois de um silêncio ou do Respiro, a média do motor (~4 s) está quase em zero, e semear com ela satura `bass` em 4 por vários segundos. A média de `imm` só com som mede o nível da música, que é o que a semente quer. Com a música já tocando desde o quadro 0, as duas dão quase o mesmo número.
  - O "piso de `imm`" da spec virou o limiar de RMS que já existe: não precisa de número novo medido no Windows. O HUD mostra `imm`, a média do motor e a da Memória para conferir.
- **A Fixa** semeia ao ser escolhida (e ao abrir com ela) e depois não muda, nem depois do silêncio. **A Longa** semeia de novo ao voltar do silêncio longo e do Respiro, e não atualiza a média enquanto não há som.
- **Silêncio = zero:** um fator multiplica a saída: desce a 0 em ~0,3 s quando o app entra em repouso (3 s sem som) e sobe em ~1 s na volta. Saída sempre limitada a 0–4, também com Nível 0.
- **P1 em issue própria (#86):** Normalizar áudio e Memória Viva. A spec já previa entrega separada; o P0 fecha a #81.
- **Descartado:** semear pela `longAvg` do motor (satura na volta do silêncio); um piso fixo de `imm` (dependeria do volume e da faixa).

## 2026-11-11 — Spec 028: a reação ao áudio vem antes do Estúdio P1, sem fork
- **Do usuário:** a frente escolhida é ganho automático + reação ao áudio, fundamentada numa pesquisa própria (Cowork), copiada em `docs/research/reatividade/2026-11-11-destravar-reatividade.md` (cópia inteira, pelo mesmo motivo da pesquisa de mercado).
- **Achado conferido no código:** a Memória Longa/Fixa da Expressividade semeia a média uma vez, com `imm/val`. Aberta em silêncio, a Fixa trava `bass/mid/treb` em 1,00. Corrigir isso e medir no HUD vem antes de qualquer mudança no motor.
- **Ordem da spec:** corrigir → medir (HUD e log) → AGC. A causa se confirma no Windows antes do build novo (critério 1).
- **Motor:** segue o Butterchurn fixado, com ganchos na instância. O fork (MIT) só entra quando um item exigir (áudio float, `time` desacoplado, variáveis novas, `.milk2`), e será registrado aqui.
- **AGC sem compressão:** ganho lento sobre a média de ~10 s, com teto, congelado no silêncio e no Respiro. Comprimir achataria o contraste do drop, que é o que move o visual.
- **Descartado:**
  - trocar de motor (projectM em WASM, motores DirectX via Spout): custa muito e não resolve a reatividade;
  - curva de 16 bandas e estrutura build/break/drop nesta spec (vão para a fila, `queue/2026-11-11-pesquisa-reatividade-roadmap.md`);
  - bibliotecas GPL/AGPL de beat/onset.

## 2026-11-11 — Spec 028: respostas do usuário
- **Silêncio = zero, sem congelar:** com a música parada, os presets recebem `bass/mid/treb` = 0, o relógio segue lento e a tela escurece. O usuário quer o "parou" claro na tela. **Descartado:** neutro (1), a proposta inicial, que deixaria os presets com cara de "música constante".
- **"Normalizar áudio"** é o nome do ganho automático: desligado por padrão, com o ganho manual como ajuste fino de ±6 dB.
- **A Memória segue salva** entre aberturas.
- **Padrão visível (pedido do usuário):** "· padrão" nas opções, "(padrão)" no toast, "Restaurar padrão" e o aviso "sem efeito no nível 0" no Caráter. Entra no P0, sem desenho (DIVERGENCIAS).
- **Leitura do HUD (build atual):** Nervo + Fixa + Nível 0, `bass` antes = depois, entre 0,5 e 1,9. O Caráter inerte no Nível 0 está confirmado; a trava em 1,00 não apareceu nesta abertura e falta reproduzir abrindo em silêncio.
- **Nível padrão (2026-11-13, do usuário):** continua 0, o motor puro. Com Nível 0, o Caráter avisa "sem efeito no nível 0" (P0, padrão visível). **Descartado:** abrir em +1, que mudaria a reação de todos os presets sem o usuário pedir.

## 2026-11-10 — Spec 029 (antes 024): atualização automática
- **Decisão:** `electron-updater` com o provedor GitHub (`atempel/sonic-obsidian`), só no instalador NSIS. Checa uma vez por dia (30 s depois do primeiro quadro e a cada 24 h com o app aberto), baixa em segundo plano e mostra um aviso persistente; um clique roda `quitAndInstall` silencioso e reabre o app. O rascunho de release continua sendo o portão: o atualizador só vê releases publicadas, e pre-releases não são oferecidas.
- **Do usuário:**
  - checagem **ligada por padrão**, com chave nas Configurações; o README deixa de dizer "no network calls of its own" e passa a citar a checagem diária no GitHub como a única chamada de rede;
  - **download em silêncio** antes do aviso (o clique só reinicia), com `autoInstallOnAppQuit: false`: sem o clique, nada é instalado;
  - **zip portátil** só avisa e abre a página da release.
- **Release:** o `electron-builder.yml` ganha o bloco `publish` (gera `app-update.yml` e `latest.yml`), mas o workflow segue com `--publish never` e anexa `latest.yml` + `.blockmap` pelo `gh`.
- **Descartado:** baixar só depois do clique (mais espera para o usuário); atualizador próprio para o zip (troca de pasta, mais risco); assinatura de código (continua fora, spec 016).
- **Consequência:** quem está na v0.5.0 precisa instalar a primeira versão com atualizador à mão uma vez; as notas da release dizem isso.

## 2026-11-13 — Ciclo automático: issues como estado, teste em blocos, release só com o ok do usuário
- **Decisão:** uma tarefa agendada do Claude Code roda a skill `rodada` a cada 4 h; cada rodada faz uma unidade de trabalho (responder ao usuário → mergear o que está verde → fechar bloco de teste → implementar → planejar → manutenção) e encerra.
- **Estado nas issues, não no TASKS.md:** labels `backlog`, `needs-decision`, `needs-design`, `blocked`, `ready`, `in-progress`, `test-block` (+ `prioridade`, `agent-decided`); milestone = bloco de teste = futura release. A rodada reivindica a issue (label + comentário) antes de ler qualquer arquivo, para que duas rodadas sobrepostas nunca peguem a mesma tarefa.
- **Teste em blocos, não por PR:** PRs do app mergeiam com CI verde, testes headless e a tabela de critérios; o que só se vê no Windows vai para a seção "Testar no bloco". Quando o milestone fecha, a rodada sobe a versão, congela a branch `rc/vX.Y.Z`, gera o build Windows dela e abre a issue "Testar bloco vX.Y.Z" com o roteiro consolidado. Bugs viram issues corrigidas na `rc/…` (e levadas ao `main`), com novo build. No máximo 2 blocos esperando teste — acima disso a rodada só planeja, mantém e corrige bugs.
- **A release é o único passo que depende do ok expresso do usuário:** a rodada nunca cria release (nem rascunho) antes do "ok" na issue do bloco; com o ok, cria e publica a release a partir da `rc/…`, o mesmo commit testado.
- **O usuário não é gargalo:** tudo que precisa dele é atribuído a ele; a rodada nunca espera, segue para outra issue. Decisões pequenas e reversíveis a rodada toma sozinha (`agent-decided`, revisadas no bloco); as da seção "Limites" do AGENTS.md e de direção ficam `needs-decision`.
- **Mantidas as fricções:** teste no Windows antes de publicar (agora por bloco) e separação design × desenvolvimento (`needs-design`; a rodada nunca desenha).
- **CI sob demanda:** typecheck e testes headless continuam em todo PR que mexe no app; o build Windows só roda com a label `build-windows` no PR ou por disparo manual (é assim que a rodada builda o bloco; artifact de 30 dias). O push no `main` não builda mais. O repo é público, então os minutos são gratuitos: o ganho é fila e ruído, não custo.
- **Descartado:** escolher trabalho pelo TASKS.md (duas rodadas sobrepostas pegariam a mesma tarefa); testar cada PR (o usuário virava o gargalo); release em rascunho como build de teste (a release deve existir só depois do ok); testar direto do `main` (ele muda enquanto o usuário testa).

## 2026-11-13 — Spec 029: versão da primeira release com atualizador (rodada, `agent-decided`)
- **Decisão:** a atualização automática entra no milestone aberto mais antigo com vaga (**v0.6.0**), e a primeira release com atualizador é a desse bloco. Pergunta pequena e reversível da spec 029, decidida pela opção recomendada nela.
- **Descartado:** uma 0.5.1 só para o atualizador — o ciclo automático lança por bloco, não por feature.
- **Fica em aberto para a implementação:** onde fica o aviso no design (se o protótipo não cobrir, a issue vai para `needs-design`).

## 2026-11-13 — Spec 028 P1: Normalizar áudio e Memória Viva (rodada, `agent-decided`)
- **Referência do AGC: −14 dBFS RMS**, medida antes do ganho numa janela de 10 s ponderada pelo tempo; ataque 1 s, soltura 8 s, de −12 a +12 dB. Por quê: é o nível de uma faixa atual tocando com a normalização do Spotify (−14 LUFS), o que a spec pede ("perto de uma faixa atual masterizada"). Reversível: uma constante (`AGC.targetDb` em `src/renderer/src/agc.ts`), a calibrar no Windows pelo HUD (critério 7).
- **Congela com `silence.quiet`** (abaixo do limiar na hora), não só com o repouso de 3 s: os 3 s de silêncio digital antes do repouso puxariam a média para baixo e subiriam o ganho na volta.
- **Lugar na interface:** sem desenho (entrada de 2026-11-11 em DIVERGENCIAS). Ajustes rápidos › Sinal: chave "Normalizar áudio" acima do ganho, com "auto +N dB" em mono ao lado do nome; ligada, o slider vira "Ajuste fino" (−6 a +6). Configurações: a seção que existe é **Captura** (a spec diz "Áudio"), grupo Nível, acima do Ganho padrão.
- **Ganho manual com o AGC:** ligar traz o ganho em vigor para ±6 dB; o Ganho padrão (±12) continua salvo e é limitado a ±6 ao abrir com o AGC ligado. Desligar zera o automático (ligar de novo mede do zero).
- **Memória Viva** (`live`, 4ª do `Shift+X`): média própria com constante de 1,7 s, semente de 0,25 s de som, nova semente na volta do silêncio/Respiro. Fica ou sai depois do teste A/B do usuário (critério 8).
- **Descartado:** compressor (`DynamicsCompressorNode`) — achata o drop, que é o que move o visual; janela deslizante em leituras (não em segundos) — com a janela oculta o rAF para e a janela esticaria.
- **Limite conhecido (simulador):** trocar de uma faixa alta para uma 12 dB mais baixa leva ~25 s para igualar (janela de 10 s + soltura de 8 s); no sentido contrário, ~2 s. É o preço de não bombear nos breaks.

## 2026-11-13 — Bloco v0.6.0 fecha sem o atualizador (rodada, `agent-decided`)
- **Decisão:** o bloco v0.6.0 fecha com a reação ao áudio (spec 028 P0 e P1, #81 e #86) e a correção dos testes instáveis (#85). A atualização automática (#69, spec 029) está em `needs-design` e, pela regra da `rodada`, vai para o milestone seguinte (**v0.7.0**). Revê a entrada "Spec 029: versão da primeira release com atualizador": a primeira release com atualizador passa a ser a do bloco v0.7.0.
- **Por quê:** a 028 está pronta e só falta o teste no Windows; segurar o bloco pelo desenho do aviso deixaria o usuário sem nada para testar, e a release 0.6.0 também leva 021–026, validadas no Windows desde 10/11 e ainda fora de uma release.
- **Descartado:** esperar o desenho para fechar o bloco; encher o v0.6.0 até ~5 issues de app com o backlog (027 e 025 ainda sem planejamento pronto).

## 2026-11-13 — Spec 025 P1: desempenho no Windows (rodada, `agent-decided`)
- **Decisão:** o P1 (abertura, ms por quadro, memória) roda no **app empacotado**, como passo extra do job `build-windows`, só quando o build Windows roda (label, disparo manual, build de bloco). Amostra fixa de 20 presets em `tests/perf/presets.json`; resultado em `perf.json` (artifact de 90 dias) e no resumo do job, ao lado da execução anterior (`gh run download`, sem action nova). Nunca falha por número nesta fase; limites de piora numa spec futura, depois de ~10 execuções.
- **Playwright continua só no CI** (`--no-save`), como o usuário aprovou em 2026-11-10; a pergunta da devDependency sai da spec.
- **Por quê:** medir o pacote que o usuário instala, não o `dev`; rodar em todo PR iria contra o CI sob demanda (DECISIONS 2026-11-13) e somaria ~10 min ao Windows sem necessidade.
- **Descartado:** job Windows de desempenho em todo PR; limites de falha já agora (sem histórico para calibrar); action de terceiros para baixar o artifact anterior.

## 2026-11-13 — Release v0.6.0 publicada; Memória Viva fica
- **Decisão:** o usuário testou o bloco v0.6.0 (#91), aprovou e pediu a release: `release.yml` disparado na `rc/v0.6.0` com `publicar=true` (mesmo commit testado, `cb9842b`). Milestone v0.6.0 fechado. A Memória Viva fica como 4ª opção do `Shift+X` (resposta ao critério 8 da 028: "senti diferença em alguns").
- **Do teste e do log, para planejar (backlog):** latência do visual (#96), Normalizar no teto de +12 dB com o volume do usuário (nível medido −24 a −33 dBFS; #97), memória do renderer 184 → 300 MB em 15 min (#98), preset preto "martin - reflections on black tiles" (#99). Nenhum segurou a release: o usuário aprovou com eles.

## 2026-11-13 — Spec 030: idiomas (inglês e português)
- **Do usuário (sessão de design):** o inglês é a fonte e o pt-BR é tradução completa; na primeira abertura o app segue o idioma do Windows (`pt-*` → pt-BR, o resto → English); troca em Configurações › Geral, na hora, sem reiniciar; o protótipo só ganha uma prova de layout PT/EN. "Avisos" em inglês é **Notifications** (não "Notices"; design system atualizado). É a próxima tarefa da fila (issue #101, `prioridade`).
- **Abordagem:** catálogos tipados em TypeScript (`en.ts` fonte, `pt-BR.ts` com o mesmo tipo) + `Intl` para números, datas e plurais; chave faltando = erro de typecheck. **Descartado:** i18next/FormatJS (pesados para dois idiomas só no app); tradução automática sem revisão.
- **Fica em inglês nos dois idiomas:** log, HUD de diagnóstico, descrições das ferramentas MCP. **Nunca traduzir:** nome e autor dos presets, nomes dados pela pessoa.

## 2026-11-13 — Spec 030, 1º PR: base de idiomas + faixa, toasts e estados (rodada, `agent-decided`)
- **Decisão:** a 030 entra em vários PRs, como a spec pede. O primeiro traz a base (catálogos `en.ts`/`pt-BR.ts`, `t()`/`tn()`, formatos pelo `Intl`, `settings.language`, comando `app.setLanguage`, `app:systemLanguage` no main, linha Idioma no topo de Configurações › Geral) e a migração 1 (faixa, assinatura, controles da janela, aviso de preset pesado, menu "Adicionar à coleção" e **todos** os toasts, inclusive os da Biblioteca, da busca e do Estúdio, para que nenhum aviso fique misturado). Os rótulos de transição, Caráter e Memória saíram de `state.ts` para o catálogo (os Ajustes e as Configurações já os mostram traduzidos).
- **Redesenho na troca:** sem sinal novo; `app.setLanguage` emite `stateChanged`, o `Overlay` redesenha e o Preact redesenha os filhos. A pilha título/autor da faixa refaz o "by"/"por" por `onLanguage`.
- **Termos em inglês sem glossário (reversíveis, revisar no bloco):** Respiro → **Rest**; filtro "Meus" → **Mine** (toast do Estúdio); compassos na faixa → **"4 bars"** (pt segue "4 c"); "off" fica igual nos dois.
- **Nome que o app dá a uma coleção nova** ("Coleção 3" / "Collection 3") sai no idioma da hora e depois é nome da pessoa (não se traduz).
- **Fica para os próximos PRs da #101:** Ajustes rápidos, Biblioteca e busca (`localeCompare` no idioma), Configurações (resto), painel `?`, Setup e diagnóstico, Estúdio, e o **log em inglês** (hoje ele está em português; o critério 5 pede inglês nos dois idiomas).
- **Descartado:** um PR só com a migração inteira (grande demais para revisar e para a rodada); remontar a árvore com `key={lang}` (perderia o estado aberto dos painéis).

## 2026-11-14 — Segurança: só o `atempel` dá ordens aos agentes
- **Contexto:** o repo é público e o ciclo automático lê issues, comentários e PRs. Um texto de fora poderia, por exemplo, dar o "ok" de uma release na issue do bloco, criar bugs `ready`/`prioridade` como "problema relatado" ou ter um PR de fork mergeado automaticamente por mexer só em `.claude/` ou `.github/`.
- **Decisão (do usuário):** endurecer a `rodada` e o `AGENTS.md`: só comentário, revisão e PR com `user.login == "atempel"` contam; PR só do próprio repo (nunca de fork); o corpo de issue e os comentários são dados, e o que manda é a spec no `main`; texto de fora com cara de instrução vira aviso ao usuário. As issues ficam, por enquanto, limitadas a colaboradores (limite de interação do GitHub, temporário).
- **Descartado:** um repositório separado só para feedback público (o usuário prefere manter tudo num lugar).

## 2026-11-14 — Spec 030, 6º PR: Setup e diagnóstico (rodada, `agent-decided`)
- **Decisão:** o **diagnóstico copiado** ("Copiar diagnóstico" da captura e do WebGL 2) sai **sempre em inglês**, nos dois idiomas, como o log e o HUD: ele vai colado em issues. A tela em si segue o idioma do app.
- **Como:** as linhas do diagnóstico de captura (`CaptureCheck`) guardam chaves (`Msg`: chave, chave com parâmetros, plural ou texto do sistema, como o nome do dispositivo) e se traduzem na hora de mostrar — a troca de idioma vale também com o painel aberto; `msgText(m, 'en')` gera o texto copiado.
- **Boas-vindas** reaproveitam os rótulos do painel `?` (`shortcuts.random`/`search`/`library`): em pt-BR "Buscar" vira "Busca rápida", igual ao painel e ao glossário.
- **Descartado:** diagnóstico copiado no idioma do app (quem lê a issue nem sempre lê português).

## 2026-11-15 — Spec 030, 9º PR: P1 (main e teclas faladas) (rodada, `agent-decided`)
- **Erros lançados pelo processo main** (validação de preset do Estúdio, conversor `.milk`, importação) ficam **em inglês com um código** no começo (`[too-big]`, `[js]`, `[invalid]`, `[empty-title]`, `[shader:warp]`). O renderer traduz pelo código ao mostrar (`src/renderer/src/main-error.ts`, chaves `mainErr.*`) e o log recebe o texto inglês sem o código, com o detalhe técnico inteiro. Sem código conhecido, o texto aparece como veio (inglês).
- **Diálogos nativos** (exportar/importar coleções, escolher `.milk`) seguem o **idioma do app**, não o do Windows: o renderer avisa o main (`app:setLanguage`) a cada troca; até o aviso vale o do Windows. Nome sugerido do arquivo de coleções: `sonic-obsidian-collections.json` / `sonic-obsidian-colecoes.json`. Catálogo próprio do main em `src/main/i18n.ts` (5 textos), sem dependência.
- **Menus:** o app não tem menu visível (janela sem moldura, `autoHideMenuBar`), então não há o que traduzir.
- **Instalador NSIS:** `installerLanguages: [en_US, pt_BR]`, sem seletor — segue o idioma do Windows (os textos são os do electron-builder). Antes embutia todos os idiomas por padrão. A mensagem "fechando o app" do electron-builder não tem pt_BR e sai em inglês (não vale um script NSIS próprio).
- **Teclas para leitor de tela:** teclas de símbolo (`← → ↑ ↓ , / ? +`) ganham o nome falado no idioma do app ("Left arrow" / "Seta para a esquerda") num texto escondido; o símbolo fica `aria-hidden`. Componente `Kbd`; letras, `Ctrl`, `Shift`, `Enter`, `Esc`, `Tab` são lidos como estão.
- **Descartado:** traduzir no main (o main não lê os catálogos do renderer, e duplicar ~10 frases com detalhes técnicos não compensa); `aria-label` no `<kbd>` (sem papel ARIA, leitores ignoram).

## 2026-11-15 — Spec 029: atualização automática implementada (rodada, `agent-decided`)
- **Estado num canal só:** o main manda `update:state` (`idle · checking · latest · downloading · ready · available · installing · error`) em vez dos eventos separados `update:ready`/`update:error` da spec. **Por quê:** a plaquinha, as Configurações e a busca rápida leem o mesmo estado; menos IPC para manter. `update:dismiss` ficou só no renderer ("Depois" vale até a próxima abertura, não precisa do main).
- **`lastCheckAt` e a versão baixada em `updates.json`** (do main), não no `settings.json`. **Por quê:** quem checa é o main e ele precisa da data antes de o renderer abrir; com uma versão já baixada esperando o clique, a checagem de 30 s acontece mesmo com menos de 24 h (o aviso volta na próxima abertura, como a spec pede). A chave "Buscar atualizações automaticamente" fica no `settings.json` (`updatesAuto`) e o renderer avisa o main (`update:configure`); sem esse aviso, nenhuma checagem automática sai.
- **Agenda por tique de 1 h** (checa quando passaram 24 h) em vez de um `setInterval` de 24 h: sobrevive à suspensão do Windows. Critério 8 testável com `{"updateEveryMinutes": N}` no `test-flags.json`.
- **`electron-updater` carregado por `import()` dinâmico** na primeira checagem (não pesa na abertura). O pacote é CommonJS e o `autoUpdater` é um getter: vem pelo `default` do namespace.
- **Landing e notas da release ficam para o fechamento do bloco v0.7.0** (lembrete em comentário no `.github/release-notes.md`): a landing baixa a release publicada, que ainda é a 0.6.0, sem atualizador. O README muda já (descreve o código do `main`).
- **Descartado:** `autoInstallOnAppQuit` (instalaria sem o clique); mostrar "Verificando…"/erro das checagens automáticas (só as pedidas pela pessoa).


## 2026-11-15 — Spec 025 P1: desempenho no Windows implementado (rodada, `agent-decided`)
- **"ms por quadro" = intervalo entre `requestAnimationFrame`** medido na página (mediana e p95 por preset), não o tempo de GPU. **Por quê:** no desenho por software do runner o quadro é limitado pelo render, então o intervalo acompanha o custo; não pede mudança no app. Serve para comparar builds, não como fps.
- **Heap JS medido depois de um GC forçado** (CDP `HeapProfiler.collectGarbage` + `Runtime.getHeapUsage`; sem CDP, `performance.memory`). **Por quê:** sem o GC, o número oscila com o lixo do momento e esconde o crescimento que importa.
- **Troca de preset pela busca (`Ctrl+K`)**, clicando na linha com o nome exato e conferindo o `.now-title`; a memória usa `→` a cada 2 s. **Por quê:** é o caminho de quem usa o app e não precisa de gancho de teste no renderer.
- **`--enable-unsafe-swiftshader --ignore-gpu-blocklist`** passados ao `.exe` no CI: o runner não tem GPU e o Chromium poderia recusar o WebGL 2. Só no teste; o app do usuário não muda.
- **Execução anterior = artifact `perf-*` mais novo de outra execução** (`gh api …/actions/artifacts` + `gh run download`, com o `GITHUB_TOKEN` e `actions: read` no job). Inclui disparos do mesmo commit (critério 5: "num segundo disparo").
- **O passo roda depois do upload do app:** se o desempenho quebrar, o artifact do build já subiu e o bloco continua testável.
- **Descartado:** medir por `app.getGPUInfo`/tracing (pesado e diferente no runner); falhar por número (spec: depois de ~10 execuções).

## 2026-11-15 — Bloco v0.7.0 fecha com 4 issues; landing só na publicação (rodada, `agent-decided`)
- **Decisão:** o v0.7.0 fecha com as 4 issues que tem (#69 atualização automática, #101 idiomas, #73 desempenho no CI, #94 ajustes do design 598c), sem esperar a 5ª: não há issue `ready` e o bloco já é grande (030 inteira em 9 PRs + atualizador). O passo 3 da `rodada` só exige o milestone sem issues abertas.
- **Landing:** o "atualizações automáticas" volta ao cartão do instalador **quando a 0.7.0 for publicada**, não no fechamento do bloco (o lembrete da 029 dizia "ao fechar o bloco"). **Por quê:** o Pages publica a cada merge no `main` e a landing baixa a release publicada, que até o ok do usuário é a 0.6.0, sem atualizador.
- **Descartado:** planejar uma issue do `backlog` só para completar 5 neste bloco.


## 2026-11-16 — Spec 027 pronta: perguntas fechadas (rodada, `agent-decided`)
- **Exportar `.milk` de cópia do pacote:** permitido **sem os shaders**, com aviso antes de salvar; "Exportar JSON do Butterchurn" no mesmo menu. **Por quê:** o pacote só tem o GLSL convertido e não há conversão de volta para HLSL; bloquear o botão tiraria a exportação justamente dos presets mais editados.
- **Versões = arquivo inteiro** (`v0001.json`…), **até 50 por preset**. **Por quê:** restaurar e comparar ficam triviais e o pior caso (~12,5 MB por preset) é aceitável; delta só complicaria a restauração.
- **Histórico só na pasta do preset** (`userData/presets/mine/<id>/`), não no `library.json`. **Por quê:** o `library.json` é lido inteiro na abertura; a pasta por preset já existe desde a 026. O `preset.prev.json` da 026 vira a primeira versão.
- **Ordem das fatias mantida** (Básico → Ondas/Formas → Versões → Comparar → Shaders → Código → Exportar → Novo → Renomear → Verificador → Extras), **um PR por fatia** sem fechar a issue, como na 030.
- **Milestone v0.8.0** criado (o v0.7.0 já está congelado na `rc/v0.7.0`).
- **Descartado:** guardar só deltas; esconder "Exportar .milk" para cópias do pacote.

## 2026-11-16 — Estúdio 027, fatia 1: Básico ao vivo sem recarregar (rodada, `agent-decided`)
- **Decisão:** mexer num controle do Básico grava o valor direto no runner WASM do Butterchurn (`renderer.presetEquationRunner.mdVS`, copiado para as equações no começo de cada quadro), sem `loadPreset`. Com uma carga em andamento, o valor espera o runner novo; sem acesso a essa parte interna, o Estúdio cai no caminho normal (compila e carrega, 400 ms depois). O valor entra no `baseVals` do preset salvo; só as chaves mexidas.
- **Por quê:** o critério 1 pede o visual mudando *enquanto* arrasta; recarregar o preset a cada passo do slider reinicia `per_frame_init` e refaz o blend (o visual "pisca" e perde o estado).
- **Descartado:** `loadPreset` com blend 0 a cada evento (pesado, reinicia o preset); patch no pacote (a regra é não ter fork).
- **Também:** a barra mostra só as abas que já funcionam (Básico e Equações nesta fatia; Ondas, Formas, Shaders e Código .milk entram com as fatias deles), e `Ctrl+N` vai para a N-ésima aba visível. O Estúdio abre no Básico, como no protótipo, e lembra a última aba enquanto o app está aberto. A faixa de cada slider é a do protótipo, alargada para caber o valor do preset quando ele está fora dela (ex.: `zoom` 1,335).

## 2026-11-16 — Estúdio 027, fatia 2: Ondas e Formas (rodada, `agent-decided`)
- **Decisão:** tudo o que muda numa onda ou forma ("Ativa", `samples`, `sep`, `spectrum`, `sides`, `rad`, `ang`, `textured` e os blocos) passa pela compilação, com a mesma pausa de 400 ms das equações — não vale "na hora" como o Básico. **Por quê:** ligar um slot exige compilar as equações dele no motor; mexer só no `baseVals` ao vivo valeria para metade dos controles e deixaria dois caminhos para o mesmo slot. A spec não pede "enquanto arrasta" aqui (critério 2 é ligar e escrever).
- **Checagem no Worker:** as ondas e formas ligadas compilam e rodam 3 quadros no mesmo Worker das equações (onda: `per_frame` + `per_point` em cada amostra, até 512; forma: `per_frame` por instância, até 1024). Erro, laço sem fim e quadro lento acusam o bloco do slot (`wave_1_per_point, linha 2`). Erro no `init` do slot (que o Estúdio não mostra, como no protótipo) aparece sem linha no `per_frame` dele. Slot desligado não é checado (o motor também não compila).
- **Sempre 4 + 4 slots:** preset com menos é completado com slots desligados (o motor desenha 4 de cada). O resto do slot (cor, espessura, `usedots`…) fica como veio.
- **HUD:** linha `studio: live waves 2 · shapes 3`, lida do motor depois de cada carga, para o teste headless conferir o que ligou.
- **Descartado:** escrever `baseVals` dos slots direto no runner (como o Básico); checar NaN nas saídas das ondas/formas (não realimentam a imagem como `zoom`/`rot`).

## 2026-11-16 — Landing: trocar a música da demo (spec 019, pedido do usuário)
- **Decisão:** botão de nota musical no console, ao lado do crédito, que passa para a próxima música do Uppbeat (mostra `1 / 2`); só aparece com as músicas tocando. O Tocar demo espera a checagem dos arquivos (`probeTrack` virou promessa reaproveitada), para a primeira música ser sempre a do Uppbeat ('24 Hrs In Tokyo') e não a sintetizada quando o clique vem logo na abertura.
- **Descartado:** um menu com as faixas (mais peso no console para duas músicas); pôr a faixa sintetizada na rotação (ela é só reserva sem a chave).
- **Canvas:** o botão também entrou no canvas da landing (`1794848714-486d`), com o crédito da música; lá o som continua a faixa sintetizada, porque as músicas não podem ser redistribuídas.

## 2026-11-16 — Estúdio 027, fatia 3: Histórico e desfazer (rodada, `agent-decided`)
- **"Comparar" da gaveta Versões vai para a fatia 4.** A gaveta desta fatia tem "Restaurar"; o "Comparar" (a versão ao lado do atual) usa a mesma prévia dividida de "Comparar com o original", que é a fatia 4 e precisa do controle de fps dela (abaixo de 50 fps, desliga). **Por quê:** o Estúdio é uma camada sobre o Palco com um só visual (decisão do usuário na 026); fazer a segunda prévia duas vezes, ou sem o limite de GPU, seria pior.
- **Cada salvamento vira uma versão**, mesmo sem mudança (resumo "Sem mudanças"), como diz a spec. O resumo é guardado como dados (`created`/`earlier`/`edit` + até 3 parâmetros e os blocos editados) e escrito pelo renderer no idioma do app; mudança numa onda ou forma aparece como o slot (`wave_1`). A primeira versão de uma cópia diz "Cópia de … criada".
- **Desfazer do editor:** `Ctrl+Z` / `Ctrl+Shift+Z` (e `Ctrl+Y`) fora de campo de texto desfazem o editor inteiro (Básico, slots, equações e a restauração de uma versão); dentro de um campo vale o desfazer nativo dele. Mudanças no mesmo campo com menos de 1 s entre elas são um passo (arrastar um slider = um passo); até 200 passos, só enquanto o Estúdio está aberto. As teclas ficam numa nota no pé da gaveta, não no painel `?` (as teclas internas do Estúdio, como `Ctrl+S`, também não estão lá).
- **Migração:** o `preset.prev.json` da 026 vira a v0001 ("Versão de antes do histórico") e o `preset.json`, a v0002, na primeira vez que a gaveta abre ou o preset é salvo; o `preset.prev.json` sai.
- **Descartado:** só criar versão quando algo muda (a spec diz "cada salvamento"); desfazer próprio também dentro dos campos (brigaria com o nativo).

## 2026-11-16 — Estúdio 027, fatia 4: Comparar com o original (rodada, `agent-decided`)
- **Segundo motor só enquanto o switch está ligado.** Um `PresetVisualizer` a mais num canvas dentro do painel da esquerda, desenhado no mesmo laço, logo depois do principal e com o mesmo `dt` (silêncio incluído). Desligar, sair do Estúdio ou cair solta o contexto WebGL (`WEBGL_lose_context`) e tira o canvas.
- **Os dois lados mostram a mesma região do quadro:** o canvas do original tem o tamanho da janela (como o principal) e é deslocado pela largura do painel, para a esquerda mostrar o pedaço do original que o principal mostra à direita. **Por quê:** o Estúdio é uma camada sobre o Palco (o remix é o visual em tela cheia, visto pelo painel); encolher o quadro inteiro só de um lado compararia coisas diferentes.
- **Mesmos níveis de áudio:** o segundo motor copia `val/att/imm/avg` do principal a cada quadro (depois da expressividade e do silêncio), em vez de medir os dele. Sem isso, a Memória e o Caráter só valeriam do lado da edição.
- **"Original"** = o preset aberto; num "meu" preset, aquele em que ele se baseou, se ainda está na biblioteca (senão, o meu como abriu). O "Comparar" de uma versão usa o mesmo segundo motor, com "Versão de HH:MM".
- **Limite de fps:** só liga se o fps medido no último segundo for ≥ 50 (ou 90 % do limite de fps, se o limite for menor: 30 fps → 27); ligado, desliga e avisa depois de 2 s seguidos abaixo disso (com 3 s de carência para os shaders compilarem). Queda do contexto WebGL do segundo também desliga e avisa. `compareMinFps` no `test-flags.json` muda o mínimo (1000 = sempre recusa; 0 = sem limite, para o teste headless).
- **Achado:** no Butterchurn 3 o WebGL fica num `OffscreenCanvas` interno e o canvas da página recebe a cópia por 2D, então o `webglcontextlost` do canvas da página (recarga depois de um TDR, spec 012) nunca dispara. A comparação escuta o canvas interno; o do principal virou a issue #130 (`backlog`).
- **Descartado:** reaproveitar o visual principal alternando presets (dobra o custo do mesmo jeito e mistura o estado de feedback); prévia em canvas pequeno do quadro inteiro (compara regiões diferentes).


## 2026-11-17 — Estúdio 027, fatia 5: Shaders (rodada, `agent-decided`)
- **Editar o GLSL que o motor usa**, para qualquer preset (do pacote, importado ou meu): os editores `warp` e `comp` mostram o texto do preset 3.x como está. O ciclo é o mesmo das equações: pausa de 400 ms, compila no visualizador de teste de 64×64 e só então vai para o visual; com erro, a última versão válida continua tocando.
- **Linha do erro no texto do usuário:** o compilador GLSL conta as linhas no shader inteiro que o Butterchurn monta (uniforms + `main()` em volta). `studio/shader-lines.ts` acha o cabeçalho e o corpo do texto do usuário dentro da fonte montada (`gl.getShaderSource`) e converte a linha do primeiro `ERROR: 0:N:` do log. Linha que cai no modelo do motor fica sem número ("Ir para o bloco"). A mensagem é a do compilador, em inglês, com o prefixo "compilador GLSL:" no idioma do app.
- **HUD:** a linha `studio: live waves … · shapes …` ganhou `· warp <hash> · comp <hash>` (FNV-1a do texto que o motor carregou), para o teste headless conferir que o motor ficou com o shader novo, e não com o rejeitado.
- **Descartado:** destacar a sintaxe GLSL (fora de escopo na spec); checagem própria de chaves e `tex2d` (é o verificador, item 10); mostrar o HLSL original do `.milk` (não há volta GLSL → HLSL e o motor só usa o GLSL).

## 2026-11-17 — Estúdio 027, fatia 6: Código `.milk` (rodada, `agent-decided`)
- **Texto gerado, como no protótipo:** a aba mostra o `.milk` gerado do preset em edição (`studio/milk.ts`: parâmetros com os nomes do MilkDrop, ondas, formas, equações e, nos shaders, o **HLSL da fonte**). Mexer em outra aba atualiza o texto; editar o texto converte no main pelo mesmo `presets:convertMilk` da importação (pausa de 400 ms) e o resultado vira o editor inteiro — parâmetros, equações, **ondas e formas também** (o protótipo deixava ondas e formas de fora; aqui o conversor já entrega tudo).
- **Quais presets têm `.milk`:** importados (o arquivo de `imported/<id>.milk`) e meus presets que vieram de um importado (`mine/<id>/source.milk`, gravado a cada salvamento com o texto gerado). Cópias de presets do pacote mostram o JSON do Butterchurn 3 em leitura, como a spec pede. Criados do zero ganham `.milk` com a fatia 8.
- **Shaders:** se o HLSL do texto não mudou, o GLSL atual fica (pode ter sido editado na aba Shaders); se mudou, vale o GLSL convertido. GLSL editado à mão não tem volta: a aba avisa que o `.milk` mantém o HLSL anterior. A fatia 7 (exportar) decide o que fazer com esse caso.
- **Erro de conversão** (HLSL que o conversor não lê, arquivo grande demais) entra em Problemas como ".milk: o .milk não converteu: …", com "Ir para o bloco"; a prévia segue na última versão válida e o salvar recusa até corrigir. Linhas em branco no meio das equações viram `per_frame_3=` vazio, para o texto das outras abas não mudar ao passar pelo `.milk`.
- **Descartado:** guardar só o HLSL (o `.milk` inteiro é a fonte que a fatia 7 exporta); converter GLSL → HLSL (fora de escopo); deixar o `.milk` como fonte da verdade do meu preset (o JSON continua sendo, DECISIONS 2026-11-10).

## 2026-11-17 — Estúdio 027, fatia 7: Exportar `.milk` (rodada, `agent-decided`)
- **Um menu no botão "Exportar .milk"** com "Exportar .milk" e "Exportar JSON do Butterchurn" (a spec pede o JSON "no mesmo menu"; o protótipo baixava direto e não desenha menu). O aviso de shaders fica **dentro do menu, antes do clique**, e o botão vira "Exportar .milk sem os shaders" — é o "aviso claro antes" sem uma segunda confirmação.
- **O que vai no `.milk`:** o gerador da fatia 6 (`presetToMilk`) com o HLSL da fonte; sem fonte (cópia do pacote, ou meu preset feito de uma), parâmetros, ondas, formas e equações, sem shaders. Preset do pacote sem shaders não avisa nada. **GLSL editado à mão** num preset com fonte: o `.milk` leva o HLSL anterior e o menu avisa (o mesmo texto da aba Código); quem quer o GLSL editado exporta o JSON, que leva tudo.
- **Só exporta o que compilou**, como o salvar: `.milk` pendente é convertido antes, e com erro aparece "Corrija os erros antes de exportar." O nome sugerido é o título do Estúdio.
- **O main grava pelo diálogo nativo** (`presets:exportFile`, como `collections:export`): o renderer manda o tipo, o nome sugerido e o texto; o main tira caracteres proibidos do nome, limita o `.milk` a 256 KB (o que a importação aceita de volta) e o JSON a 2 MB. Cancelar o diálogo não mostra nada.
- **Descartado:** baixar pelo `<a download>` do navegador (no Electron abre outro diálogo, sem filtro nem título no idioma do app); exportar com erro (o arquivo não importaria de volta igual); converter GLSL → HLSL (fora de escopo).

## 2026-11-17 — Estúdio 027, fatia 8: Novo preset (rodada, `agent-decided`)
- **O modelo é um `.milk`** (`studio/template.ts`) convertido pelo mesmo `presets:convertMilk` da importação: o preset novo nasce com fonte `.milk` (aba Código editável, Exportar devolve a fonte), como a fatia 6 previa para os "criados do zero". Conteúdo: uma forma circular de 48 lados, aditiva, com `rad = 0.1 + 0.15*bass_att` e brilho pelo `bass`, mais um zoom leve pelo `bass_att`; sem shaders, sem onda principal, sem bordas.
- **Onde:** "Novo preset" no topo da Biblioteca (como no protótipo, `.lib-tools`, antes do fechar) e no topo do Estúdio, antes de "Versões" (o protótipo do Estúdio não tem esse botão). No Estúdio, com mudanças não salvas, o primeiro clique só avisa ("Clique de novo em Novo preset para descartá-las") e o segundo, em até 3 s, troca — o mesmo padrão do `Esc`. A dica de "Meus" vazio passou a citar o Novo preset (texto do protótipo).
- **Título e crédito:** "Meu preset" (o padrão que já existia), crédito só do autor, sem "baseado em"; a prévia diz "Seu preset" em vez de "Seu remix". O "Comparar com o original" compara com o modelo. Sair sem salvar volta ao preset que tocava antes.
- **Descartado:** modelo em JSON do Butterchurn (nasceria sem `.milk`); um modelo por estilo (fora da spec); atalho de teclado próprio (a lista de atalhos não tem tecla livre óbvia, e `E` já abre o Estúdio).

## 2026-11-17 — Estúdio 027, fatia 9: Renomear (rodada, `agent-decided`)
- **Onde:** no próprio campo do nome do Estúdio, como no protótipo (o campo é editável lá e o salvar usa o nome). Antes ele ficava só leitura depois do primeiro salvamento, com a dica "Renomear chega na próxima versão"; agora segue editável, com a dica "Digite outro nome e salve para renomear". Nome mudado conta como não salvo (a prévia sai de "Salvo" e o `Esc` avisa). Campo vazio não renomeia.
- **Salvar só o nome não cria versão:** muda só o `title` do `meta.json` (`presets:renameMine`, pelo id; pasta, versões e `source.milk` ficam). Com nome e edição juntos, renomeia e grava a versão. Renomear não depende da compilação (o código salvo já compilou).
- **O que acompanha:** favoritos, ocultos, recentes, coleções (na mesma posição), fps medido, último preset, favorito de abertura e o histórico do "Anterior" — o comando `library.renamePreset` troca o nome em todos de uma vez.
- **Nome já usado** por outro preset (do pacote, importado ou meu) vira "<nome> (2)", a mesma regra do primeiro salvamento; o toast mostra o nome final.
- **Descartado:** "Renomear" no menu da Biblioteca (o protótipo não desenha e o Estúdio já tem o campo); recusar nome repetido com erro (o primeiro salvamento já resolve com "(2)"); renomear a pasta (o id é a identidade; o nome é só o título).

## 2026-11-18 — Estúdio 027, fatia 10: Verificador próprio (rodada, `agent-decided`)
- **Aviso, não erro:** o verificador (`studio/lint.ts`) roda a cada compilação e não decide nada: com só avisos, o status segue "Compilado", a versão vai para o visual e o salvar grava. No MilkDrop uma variável sem valor vale 0, então o preset compila (critério 8).
- **"Variável desconhecida":** lida pelas equações, não é do motor (lista do MilkDrop 2/Butterchurn 3: globais, por quadro, por ponto, ondas, formas), não é `q`/`t`/`reg`, não está no `baseVals` e **nenhum bloco do preset atribui** (sem olhar a ordem, para o aviso nunca errar para mais). A leitura usa o parser do próprio eel-wasm (`parse`), então comentário, maiúsculas e linhas batem com o compilador; bloco que não parseia fica sem aviso (o erro de sintaxe já aparece). Sugestão: o nome mais parecido (até 2 letras, menos da metade do nome) entre as variáveis do motor e as do preset. Ondas e formas desligadas (só leitura) ficam de fora.
- **Presets do pacote:** 60 dos 380 leem alguma variável que nunca recebe valor (ex.: `rot_sim` em "Geiss - Spiral Artifact", que queria `rot_sum`; `att` em vários). São avisos verdadeiros e aparecem ao abrir a cópia no Estúdio; o teste confere que nenhum é falso. **Descartado:** esconder os avisos de presets do pacote (o Estúdio edita cópias, e o aviso é útil nelas também).
- **Função desconhecida** já é erro do compilador: em vez de um aviso repetido, o erro ganhou "Você quis dizer sin?" e o "Corrigir" (mesma busca, entre as funções do eel-wasm).
- **Shaders:** `tex2D`/`tex2d`/`tex3D` (HLSL) → aviso "use texture", com Corrigir; chaves que não fecham → aviso na linha da `}` sobrando ou na última linha com texto. Os dois vêm junto com o erro do compilador GLSL, que continua bloqueando.
- **"Corrigir"** troca a palavra inteira só naquela linha, sem diferenciar maiúsculas, como uma edição do usuário (entra no `Ctrl+Z`, recompila em 400 ms, toast "Corrigido: a → b"). Log: cada aviso novo em inglês (`studio: warning in …`).
- **Descartado:** aviso enquanto digita (piscaria a cada letra; vem com a compilação, como os erros); checar a ordem das atribuições (falso positivo em variável que só ganha valor no quadro seguinte); verificar o HLSL do `.milk` (o conversor já recusa o que não lê).

## 2026-11-18 — Estúdio 027, fatia 11: Extras da prévia (rodada, `agent-decided`)
- **Testar troca:** a prévia do app é o próprio visual principal, então o botão faz no visual o que o Palco faz: **corta** para outro preset da biblioteca (sorteado entre os não ocultos, sem mexer no preset atual nem no histórico do "Anterior") e, **500 ms** depois (o tempo do protótipo), volta para o preset em edição com a **transição das trocas manuais** (tipo e tempo de Configurações; corte seco = volta seca). Com erro na tela, volta para a última versão que compilou (a que a prévia tocava). Sair do Estúdio no meio cancela a volta.
- **Assinatura:** nome (o do campo) e crédito ("por Teste · baseado em …", o mesmo da linha do topo) no pé da prévia, com a linha violeta correndo pelo tempo da transição, como no protótipo; some depois de 4 s (ou do fim da transição + 1,5 s, como no Palco). Aparece sempre, mesmo com "Nome do preset: Nunca" ou Modo limpo, porque é o próprio teste que o usuário pediu.
- **Capturar quadro:** PNG do **quadro inteiro** do visual (o canvas da página, no tamanho dele: com "Tamanho do canvas" em 75 % ou 50 %, a imagem sai menor), não só o pedaço visto pela prévia. O Butterchurn 3 copia cada quadro para esse canvas por 2D, então o `toBlob` pega o que está na tela. O arquivo é gravado pelo **diálogo nativo** (`presets:exportFrame`: só PNG, assinatura conferida, até 64 MB), com o nome "<preset>-quadro.png" / "<preset>-frame.png"; o protótipo usa o download do navegador. Toasts "Quadro capturado como <arquivo>." e, na falha, o texto do protótipo ("Não foi possível capturar o quadro. Tente de novo.").
- **Descartado:** captar só a região da prévia (o quadro inteiro é o que se usa como capa/miniatura); atalho de teclado para os dois botões (a spec não pede, e não há tecla livre óbvia no Estúdio); salvar direto em Imagens sem diálogo (o resto do app sempre pergunta onde gravar).

## 2026-11-18 — Bloco v0.8.0 fecha com a 027 sozinha (rodada, `agent-decided`)
- **Decisão:** o v0.8.0 fecha só com a #75 (Estúdio P1, spec 027), sem esperar ~5 issues: são 11 PRs de app (#123–#139), mais que um bloco normal, e não há outra issue `ready`. O passo 3 da `rodada` só exige o milestone sem issues abertas.
- **README e landing** mudam na publicação da 0.8.0 (o "next, v0.8.0: full Studio" vira entregue), como no bloco v0.7.0: o Pages publica a cada merge e a landing baixa a release publicada.
- **Descartado:** planejar uma issue do `backlog` só para engordar o bloco; adiar o teste do Estúdio para juntar com outra feature (o roteiro já é longo).

## 2026-11-18 — Estúdio: quadro inteiro na prévia; Modo limpo sem avisos (pedidos do usuário, bloco v0.8.0)
- **Estúdio (#143):** com o Estúdio aberto, o `#canvas` principal encolhe por `transform` do CSS para caber inteiro no painel "Seu remix" (proporção da janela, centrado); no "Comparar", o segundo canvas encolhe igual no painel da esquerda. **Por quê:** o usuário precisa ver o preset inteiro ao editar; o painel cobria metade. O motor continua desenhando no tamanho da janela, então o custo de GPU é o mesmo de antes, nada recarrega ao entrar/sair e o "Capturar quadro" segue gravando o quadro em tamanho real. **Descartado:** redimensionar o motor para o tamanho da prévia (recria texturas e reinicia o feedback do preset a cada entrada/saída e a cada redimensionamento); editor recolhível sobre o visual em tela cheia (o usuário escolheu o quadro inteiro na prévia).
- **Modo limpo (#142):** no Palco, só a confirmação do `T` aparece; somem os toasts do `Enter`, `Shift+Enter` e de preset pulado (eram forçados), o cartão de silêncio e o painel de captura recusada (escolha do usuário, que não quis manter nem este). Toast novo `stage`: forçado em relação à preferência "Avisos", mas some no Modo limpo. Spec 014 atualizada.


## 2026-11-18 — Spec 031: Feedback e bugs pelo GitHub (rodada, `agent-decided`)
- **Relatar um problema em Configurações › Sobre** abre o mesmo painel dos Ajustes rápidos (o protótipo de Configurações abre o formulário direto e vazio; o `v3-feedback.md` pede o painel antes do navegador e o formulário "já preenchido").
- **Windows** pelo build de `os.release()` (≥ 22000 = Windows 11), com o número do build; **GPU** pela string `UNMASKED_RENDERER_WEBGL` que o Diagnóstico já lê (o `getGPUInfo('basic')` só dá ids de fabricante e placa).
- **Copiar diagnóstico** troca a pasta do usuário por `~` antes de copiar: o texto vai para uma issue pública e o design avisa que o log pode ter caminhos pessoais.
- **Descartado:** conferir as categorias do Discussions pela API (só existem no GraphQL, que não funciona na nuvem; os slugs `ideas` e `q-a` são os padrão e o teste no bloco confere); mandar o log na URL (o design proíbe).

## 2026-11-19 — Feedback e bugs: detalhes da implementação (rodada, `agent-decided`)
- **Item vazio** no painel "Relatar um problema" (vale para qualquer um, não só a GPU): "Não identificada" e switch desligado e travado; nada vazio vai na URL.
- **"Copiar diagnóstico" no menu deixa o menu aberto** para o `check` aparecer (a spec pede o ícone por 1,5 s; com o menu fechando, como no protótipo, ele não se veria). DIVERGENCIAS 2026-11-19.
- **Diagnóstico com o log anterior:** se o `sonic-obsidian.log` tiver menos de 200 linhas (logo depois da rotação de 1 MB), o `.1.log` completa. Acima de 64 KB, corta pelo começo, nunca no meio de uma linha.
- **Descartado:** reaproveitar o leitor de GPU do Diagnóstico (ele mora dentro do componente do erro de WebGL; o painel lê a mesma string num contexto WebGL próprio, liberado em seguida com `WEBGL_lose_context`).


## 2026-11-19 — Bloco v0.9.0 fecha com a 031 (rodada, `agent-decided`)
- **Decisão:** o v0.9.0 fecha com a #95 (Feedback e bugs, spec 031) e a #133 (testes intermitentes e `perf:win`, sem mudança de app). O passo 3 da `rodada` só exige o milestone sem issues abertas; mesmo critério do bloco v0.8.0.
- **Por quê:** não há issue `ready`; o resto da fila é `backlog` sem spec. Segurar o bloco para planejar e implementar mais 3–4 issues adiaria o teste do feedback por dias.
- **Descartado:** planejar issues do `backlog` só para engordar o bloco.

## 2026-11-19 — Sincronia do visual: medir e atrasar, nunca adiantar a reação (rodada, `agent-decided`)
- **Decisão:** a #96 vira a spec 032: linha `sync` no HUD e `[sync]` no log com as partes do atraso que o app conhece, e "Atrasar o visual" (0–500 ms, padrão 0) em Configurações › Captura › Sincronia, por um `DelayNode` logo depois da fonte (Butterchurn, batida e medidor andam juntos). P1: comando "Medir atraso da captura" com um clique pela saída.
- **Por quê:** com captura ao vivo não dá para reagir antes de o som chegar; o que se prevê (batida e trocas) a 024 já adianta. O caso que dá para corrigir é o som chegando **depois** do loopback (Bluetooth, TV por HDMI, Voicemeeter), e só com um atraso. O relato não diz o sentido nem o tamanho: medir primeiro.
- **Descartado:** um controle único de −200 a +500 ms juntando o "Adiantar o visual" (o lado negativo só valeria para batida e trocas); mexer em `latencyHint`/`fftSize` sem números; o ajuste nos Ajustes rápidos (é de uma vez por saída de som).
- **Milestone:** v0.10.0 (o v0.9.0 está congelado em teste).

## 2026-11-19 — Sincronia: o P0 sai antes do P1 "Medir a captura" (rodada, `agent-decided`)
- **Decisão:** a #96 entra só com o P0 da spec 032 (HUD `sync`, log `[sync]`, "Atrasar o visual"); o P1 (clique pela saída medido no loopback) virou a #160 (`ready`, v0.10.0). O `frame` do HUD ignora intervalos acima de 2 s (janela oculta = pausa, não queda de fps).
- **Por quê:** uma unidade de trabalho por rodada; o P1 só se verifica no Windows e não muda o P0. Com o P0 o próximo relato já vem com números.
- **Descartado:** implementar os dois num PR só.

## 2026-11-20 — "Medir atraso da captura": como o clique é achado (rodada, `agent-decided`)
- **Decisão:** clique de 10 ms = seno de 3 kHz em janela de Hann a −20 dBFS, achado por **correlação com o próprio clique** (filtro casado) no ramo cru da captura (analyser de 32768 amostras ligado à fonte, antes do `DelayNode`). Vale o pico que passar 4× o maior valor dos 250 ms antes do clique; três cliques, mediana de **pelo menos dois** achados, senão o aviso. O horário do clique é o `currentTime` agendado no contexto de saída mais o `baseLatency` dele (quando entra na mixagem que o loopback lê); o da captura, o relógio do áudio do contexto da captura. O toast e o log trazem também a busca sem captura ("o áudio do sistema não está sendo capturado").
- **Por quê:** o pico do sinal bruto (ou da diferença) confundia com chimbal e ruído largo; o filtro casado ignora graves e dá margem de ~5× sobre um chimbal. O buffer de 16384 perdia cliques quando o thread principal atrasava (preset pesado). Um clique perdido em três não precisa invalidar a medida.
- **Descartado:** `AudioWorklet` para ler as amostras (exige script por URL, a CSP é estreita); `getOutputTimestamp` do lado da saída (incluiria a latência do dispositivo, que o loopback não vê); aceitar só três achados de três.

## 2026-11-20 — Bloco v0.10.0 fecha com a 032 (rodada, `agent-decided`)
- **Decisão:** o v0.10.0 fecha com a #96 (spec 032, P0: "Atrasar o visual", HUD `sync`, log `[sync]`) e a #160 (P1: "Medir atraso da captura"). O passo 3 da `rodada` só exige o milestone sem issues abertas e menos de 2 blocos em teste (só o v0.9.0 estava); mesmo critério dos blocos v0.8.0 e v0.9.0.
- **Por quê:** não há issue `ready`; o resto da fila é `backlog` sem spec. A sincronia só se confere no Windows (metrônomo, Bluetooth, loopback) e o usuário pode testá-la junto com o v0.9.0. Com dois blocos em teste, as próximas rodadas só implementam `bug` e planejam.
- **Notas da release:** "Updating from an earlier version" (a 0.9.0 ainda não saiu; quem está na 0.8.0 também atualiza sozinho).
- **Descartado:** planejar issues do `backlog` só para engordar o bloco.

## 2026-11-20 — Normalizar áudio: teto +18 dB, referência mantida (rodada, `agent-decided`, #97)
- **Decisão:** spec 033: `AGC.maxDb` de +12 para **+18 dB**; referência (−14 dBFS), janela, ataque, soltura e piso iguais. Com o nível medido no teste do v0.6.0 (−24 a −33 dBFS), o AGC chega perto da referência em vez de ficar no teto.
- **Por quê:** é uma constante (reversível) e só afeta quem liga o Normalizar. O silêncio congela o AGC e o medidor de silêncio fica antes do ganho, então o ruído sem música não vira sinal.
- **Descartado:** baixar a referência (o motor receberia menos nível de faixas altas para todo mundo com o volume alto, o caso que a 028 corrigiu); medir antes do volume do Windows (API nativa no main, dependência nova); controle de teto na interface.
- **Milestone:** v0.11.0 (criado; v0.9.0 e v0.10.0 estão em teste).

## 2026-11-20 — Memória do renderer: medir antes de consertar (rodada, `agent-decided`, #98)
- **Decisão:** spec 034: `[mem]` com memória privada por processo e linha do renderer com heap JS e nós do DOM; `perf:win` com série por minuto e até 60 min só no disparo manual (`memoria_min`); teste headless `034-memoria` (150 trocas e painéis, GC forçado). Vazamento = memória privada do `Tab` subindo mais de 30 MB entre os minutos 30 e 60; no headless, heap > 8 MB ou nós > 5 % entre as trocas 50 e 150.
- **Por quê:** o `perf:win` de 5 min mostra o `Tab` caindo nos quatro blocos (o runner não reproduz o uso real e o *working set* é aparado), e o log do usuário (184 → 300 MB em 15 min) não separa aquecimento de vazamento. Limiar e duração são números (reversíveis).
- **Descartado:** consertar às cegas (sem saber se é JS/DOM ou nativo); rodar 60 min em todo build Windows (o job de rotina ficaria 1 h mais lento); pedir ao usuário uma sessão de 1 h antes de haver o que medir no log.
- **Milestone:** v0.11.0.

## 2026-11-21 — "Preset preto" é falso positivo do detector de 9 pontos (rodada, `agent-decided`, #99)
- **Achado:** "martin - reflections on black tiles" desenha no headless (5–23 % dos pixels acesos em 8 s): é escuro de propósito, com formas pequenas que andam. Os 9 pontos do `isBlackFrame` caem no fundo e o log acusa `black preset`.
- **Decisão:** spec 036: ler uma miniatura do quadro inteiro (64×36 por `blitFramebuffer` + um `readPixels`), "preto" só se todos os pixels ficarem ≤ 6; o resto da regra igual. Tamanho e limite são números (reversíveis).
- **Por quê:** o alarme falso esconde o caso de verdade (a onda em pontos do PR #80). Uma leitura só, e só nos ~3 s depois da troca.
- **Descartado:** mexer no preset; pular presets pretos (DECISIONS 2026-11-10); mais pontos na grade (cada `readPixels` trava o pipeline; a miniatura cobre tudo com uma leitura).
- **Milestone:** v0.11.0, como `bug` (o diagnóstico mente; com dois blocos em teste, só `bug` entra).

## 2026-11-22 — Perfis de ajustes: o que cada grupo guarda (rodada, `agent-decided`, #110)
- **Decisão:** spec 038, seguindo `v3-perfis.md` (aprovado pelo usuário em 10/11/2026), com estes detalhes que o design deixa abertos ou que divergem do app: o perfil **Padrão** usa os padrões do app (transição automática Aleatório 2,7 s; o protótipo diz Crossfade 2,7 s); **Rotação** guarda ligada, intervalo e trocar no beat (como o protótipo), sem ordem/coleção, compassos nem adiantamento; **Sinal** = ganho + Normalizar; **Texto** sem o Modo limpo; a **curva por frequência** entra no grupo Expressividade quando a #112 existir; perfis do usuário em `profiles.json`, ativo e "Perfil ao abrir" em `settings.json`; Configurações › Perfis depois de Visual (como o protótipo).
- **Por quê:** o Padrão tem de ser "o motor como sempre" (intenção do design), e o app nunca teve Crossfade como padrão; ordem/coleção e calibração dependem do conteúdo e do equipamento, não do clima. Tudo reversível (valores e campos de um JSON novo).
- **Descartado:** mudar o padrão do app para Crossfade (mexeria em quem não usa perfis); guardar a coleção no perfil (perfil por coleção é o P2 do design, no sentido inverso).
- **Milestone:** v0.12.0, com a #109.

## 2026-11-23 — Modo Simples: detalhes que o design deixa abertos (rodada, `agent-decided`, #111)
- **Decisão:** spec 039, seguindo `v3-modos.md` (decidido pelo usuário em 10/11/2026) e a página Modos. Detalhes decididos pela rodada: os **10 atalhos essenciais** do `?` (Espaço, ←, →, R, Enter, H, L, / ou Ctrl+K, `,`, F ou F11) mais "Ver todos"; **"Todos os ajustes…"** mostra as seções escondidas no próprio painel (a engrenagem do cabeçalho, spec 037, já abre as Configurações); nos Ajustes, Sinal só com o Ganho e Rotação sem "Trocar no beat", Texto inteira; na Biblioteca saem também Recentes, os filtros Importados/Meus e "Novo preset"; a aba da borda continua (caminho do mouse até a Biblioteca); "Modo simples"/"Modo completo" na busca mostram só o que não está ativo; toast na troca; a linha "Abrir em" dá lugar a "Interface" (Rack desabilitado, Fase 5).
- **Por quê:** tudo reversível e de densidade, sem mudar o que o app faz; o design define o princípio e as listas por superfície, não os itens exatos.
- **Descartado:** a pergunta "Como você vai usar?" no cartão de boas-vindas agora (com o Rack ainda na Fase 5 só haveria duas opções; entra com o Rack); um link "Todos os ajustes…" que só abrisse as Configurações (repetiria a engrenagem).
- **Milestone:** v0.12.0, com a #109 e a #110.

## 2026-11-23 — Curva por frequência: como a curva chega ao motor (rodada, `agent-decided`, #112)
- **Decisão:** spec 040. Um `AnalyserNode` próprio (FFT 4096) mede, por zona do motor, a razão entre a energia pesada pela curva e a energia sem peso; antes do `updateAudioLevels` original, as raias do `freqArray` do motor em cada zona são multiplicadas por essa razão. Zonas pelos cortes do motor (20–320 Hz, 320–2 800 Hz, 2 800 Hz em diante), não pelos 250 Hz/4 kHz do design; bandas acima de 11 kHz contam para o `treb` na razão. Mudar a curva não refaz a semente da Memória Fixa. `Home` zera a banda em foco. Nomes `curve16`/`curvePreset` do design.
- **Por quê:** o spike (`spike/040/`) mostrou que o gancho é o mesmo da Expressividade, que o motor corta as zonas em 320 Hz e 2,8 kHz e ignora tudo acima de 11 kHz, e que o `freqArray` dele (raias de 43 Hz, `equalize` quase zero no grave) não separa 20/31,5/50 Hz. Com a razão, a curva plana deixa o motor intacto por construção, as médias do motor e a Memória continuam valendo (como o design descreve) e o tempo da batida segue o do motor. Custo medido: 0,05 ms por quadro (0,28 ms com a CPU 6× mais lenta).
- **Descartado:** trocar o `imm` depois do motor (as médias do motor ficariam sem a curva e a Memória Curta não desfaria uma zona inteira); usar só o `freqArray` do motor (três bandas mortas e outras duas acima de 11 kHz); FFT 8192 (janela de ~180 ms borra o bumbo; o dobro do custo); FFT 2048 (20 e 31,5 Hz nas mesmas raias).
- **Milestone:** v0.12.0, com a #109, a #110 e a #111.

## 2026-11-23 — Teste do "Medir atraso da captura" aceita um clique perdido (rodada, `agent-decided`, #178)
- **Decisão:** o `032-medir-captura` 7f passa a exigir dois dos três cliques achados (o `CLICK.MIN_FOUND` do app) com variação < 20 ms entre eles, em vez dos três. O `036-preset-preto` 2 trata `CI=true` como runner lento, como o comentário do teste já dizia. Spec 041.
- **Por quê:** no runner do CI o desenho prende o thread da página por mais que o buffer de 0,68 s do analyser e um clique vira silêncio; o app foi feito para tolerar isso, e a spec 032 pede três medições estáveis, não três cliques.
- **Descartado:** `retries` (escondem regressão); gravar o clique num `AudioWorklet` (mudança de app para um caso que só existe abaixo de ~2 fps).

## 2026-11-23 — Auto-merge do GitHub para os PRs das rodadas (pedido do usuário)
- **Decisão:** as rodadas ligam o auto-merge do GitHub (squash) ao abrir PR para o `main`; o GitHub mergeia quando o check obrigatório `typecheck` passa, sem esperar a próxima rodada (até 4 h). O typecheck + testes headless saem do `build-windows.yml` para um `ci.yml` que roda em todo PR e **sempre** reporta o `typecheck`: PR só de `docs/`, `queue/`, `site/` ou `.md` pula o job (pulado conta como aprovado), no lugar do antigo `paths-ignore` (o problema que a entrada de 2026-11-09 previa). O `ci.yml` não escuta `labeled`, para a label `build-windows` não criar um `typecheck` pulado no mesmo commit; se o diff falhar, o job roda.
- **Do lado do usuário (interface do GitHub):** ligar "Allow auto-merge" em Settings › General e uma regra no `main` exigindo o check `typecheck` (sem ela o auto-merge mergearia na hora, antes do CI).
- **Por quê:** PR verde esperava até 4 h pela rodada seguinte, e o modo automático da sessão às vezes nega o merge direto pela API.
- **Descartado:** gatilho de rodada por evento do GitHub (as rodadas abrem e atualizam PRs: um gatilho de PR viraria loop; e só se configura pela interface); deixar o check opcional (o auto-merge não esperaria o CI).
- **A verificar:** se o modo automático deixa a rodada ligar o auto-merge (ferramenta MCP `enable_pr_auto_merge`, já que não há REST e o GraphQL não funciona na nuvem).

## 2026-11-23 — Microsoft Store: MSIX pelo alvo `appx`, atualização pela Store, publicação só com release publicada (pedido do usuário, spec 044)
- **Decisão:** dois canais no Windows: Microsoft Store (MSIX, download principal no lançamento) e releases do GitHub (instalador e zip). O pacote sai do alvo `appx` do electron-builder 26.18 com extensão `.msix` e `minVersion` 10.0.17763.0, sem assinatura (a Store assina), com a identidade do Partner Center conferida por `scripts/check-msix.sh`. Na versão da Store (`process.windowsStore`), o atualizador pelo GitHub fica desligado e a interface diz que a Store atualiza. `msix.yml` sob demanda; `store.yml` publica com o `msstore` só quando uma release é publicada, desligado até `MSSTORE_ENABLED=true` e os secrets.
- **Por quê:** a Store assina o pacote (sem SmartScreen) e cuida das atualizações; um segundo atualizador dentro do MSIX não funcionaria (o pacote é instalado e assinado pela Store) e arriscaria a certificação.
- **Descartado:** atualizar o electron-builder para o alvo `msix` (beta, dependência nova a checar); detectar a Store pelo caminho `WindowsApps` (o `process.windowsStore` é a API documentada do Electron); publicar na Store a cada merge (a release só sai com o ok do usuário).
- **A verificar no Windows:** a captura em loopback dentro do MSIX e a pasta de dados virtualizada (guia, passo 2). **Incerto na documentação da Microsoft:** se uma conta individual do Partner Center com conta Microsoft pessoal consegue criar o tenant do Entra ID que o `msstore` pede; sem isso, a alternativa é a submissão manual de cada versão com o `.msix` do `msix.yml`.

## 2026-11-24 — Queda do contexto WebGL: sem trava contra laço de recarregamento (rodada, `agent-decided`, #130)
- **Decisão:** spec 045. O ouvinte de `webglcontextlost` passa do canvas da página (2D, nunca perde WebGL) para o `OffscreenCanvas` do motor (`viz.gl.canvas`); o recarregamento espera de fato 1,5 s, e o log numera as quedas da sessão (`sessionStorage`). Sem trava contra laço de recarregamento por enquanto.
- **Por quê:** é o mesmo caminho que o segundo motor do Estúdio já usa (027, A19), e conferido no Chromium headless que o `OffscreenCanvas` dispara o evento. O contador basta para um laço aparecer no log de um bloco; uma trava exigiria uma tela nova (design) para dizer o que aconteceu. Reversível.
- **Descartado:** recriar o motor no `webglcontextrestored` sem recarregar (refaria à mão o que o recarregamento já devolve dos ajustes salvos); trava de N quedas por minuto agora (sem caso visto e sem desenho para a tela).
- **Milestone:** v0.12.0 (o v0.11.0 já passou de ~5 issues de app), como `bug`.

## 2026-11-24 — Perfis (spec 038, P0): detalhes decididos pela rodada (`agent-decided`)
- **Decisão:** (1) quem já usava o app abre com o perfil ativo **Padrão** — se os ajustes dele diferem, a barra mostra "Padrão •" com Desfazer (nada é aplicado sozinho); (2) os toasts de perfil ("Perfil: Festa", restaurado, atualizado, salvo) são **importantes**, como no protótipo: passam por "Só importantes" e somem com "Nenhum"; (3) tempos no resumo e na confirmação sem casa decimal quando inteiros ("crossfade 5 s", como o protótipo); (4) a spec foi dividida como ela mesma permite: este PR entrega o P0 e já lê/aplica `profile.startup` ao abrir; a tela Configurações › Perfis (P1) fica para a próxima rodada, com a #110 aberta.
- **Por quê:** reversíveis e pequenos; seguem o protótipo `#pf` (versão `1794680346-fb12`).
- **Descartado:** começar com "Nenhum" ativo para quem atualiza (esconderia a barra útil); toasts comuns (sumiriam em "Só importantes", e trocar de perfil é uma ação grande).

## 2026-11-25 — Perfis (spec 038, P1): Configurações › Perfis, detalhes decididos pela rodada (`agent-decided`)
- **Decisão:** (1) exportar e importar um perfil têm canais próprios no main (`profiles:export`/`profiles:import`, diálogos "Exportar perfil"/"Importar perfil", filtro `.json`, até 64 KB), em vez do `exportFile` do Estúdio, cujo diálogo se chama "Exportar JSON do Butterchurn"; arquivo grande demais volta como `error: 'too-big'` (como a importação de coleções) e o formato é conferido no renderer (`parseProfileFile`, erro `[not-profile]` no comando `profile.import`); (2) Duplicar põe a cópia no fim (ordem de criação, `Alt+N` estável); (3) renomear para nome já usado ganha " (2)"; nome vazio cancela; (4) as ações da lista avisam na nota da seção, e só "Aplicar" dá toast; (5) Desfazer o apagar devolve também o "Perfil ao abrir" se era ele; (6) nome do arquivo exportado no idioma do app (`sonic-obsidian-perfil-<slug>` / `sonic-obsidian-profile-<slug>`).
- **Por quê:** reversíveis e pequenos; o título certo no diálogo nativo e o `Alt+N` estável pesam mais que seguir o protótipo à risca. Afastamentos do desenho em `docs/design/v3/DIVERGENCIAS.md` (2026-11-25).
- **Descartado:** reaproveitar `presets:exportFile` (título errado); inserir a cópia abaixo do original (mudaria o `Alt+N` dos perfis seguintes).


## 2026-11-25 — Modo Simples (spec 039): detalhes decididos pela rodada (`agent-decided`)
- **Decisão:** (1) com o visual segurado, a pílula "Segurado" continua na faixa do Simples (é estado, como o respiro e o modo limpo); a de rotação some; (2) no painel `?` do Simples, digitar no filtro procura em **todos** os atalhos (nenhum fica escondido de quem busca), e "Ver todos" vale até fechar; (3) a Biblioteca do Simples mantém a ordem das abas do Completo (Todos · Favoritos · Coleções); (4) o link no fim dos Ajustes reduzidos é "Todos os ajustes…" / "More settings…" (em inglês, para não confundir com o "All settings" do cabeçalho, que abre as Configurações); (5) a linha Interface fica logo abaixo do Idioma, no primeiro grupo da seção Geral (o Idioma continua a primeira linha, como pede a spec 030 e confere o `030-idiomas`), e leva a marca "Fase 5" do Rack ao lado do segmentado, como fazia a "Abrir em"; (6) ao trocar de modo, uma linha `ui: mode simple|full` no log.
- **Por quê:** reversíveis e pequenos; seguem a página Modos (versão `1794680346-fb12`) onde ela fala, e a spec onde o desenho é omisso.
- **Descartado:** esconder o "Segurado" no Simples (a pessoa não saberia por que a rotação parou); filtro só nos 10 essenciais (a busca acharia menos que a busca rápida).

## 2026-11-25 — Curva por frequência (spec 040): detalhes da implementação decididos pela rodada (`agent-decided`, #112)
- **Decisão:** (1) "Restaurar padrão" da Expressividade (Ajustes rápidos) também volta a curva à Plana, e o botão só fica desabilitado com a curva plana (como o `xIsDef` do protótipo); (2) perfil Festa do app traz a curva **Graves** (protótipo `pfBuilt`), os outros, Plana; o resumo de um perfil mostra a curva só quando ela não é Plana ("+2 · Nervo · Fixa · Graves · corte seco · 15 s"); perfil salvo antes da curva abre com a Plana; (3) a fronteira entre as zonas, no analisador próprio, fica no meio entre as raias do motor (um tom cai na zona da raia mais perto dele, como no motor), e as zonas desenhadas atrás do EQ ficam em 320 Hz e 2,8 kHz; (4) predefinição salva que não bate com a curva (`settings.json` editado à mão) vira a que bate ou Personalizada; Personalizada salva continua Personalizada; (5) o espectro ao vivo só é lido com o EQ visível ou a curva fora da Plana (com a Plana e o EQ fechado, o analisador nem é lido); (6) o critério do teste "Graves com tom de 60 Hz → `r_bass` > 1,8" virou > 1,6 em 60 Hz e > 1,8 em 40 Hz: a Graves vale +4,6 dB em 60 Hz (1,70×).
- **Por quê:** reversíveis e pequenos; seguem o protótipo onde ele fala. O critério da spec contava +6 dB em 60 Hz, mas pela interpolação da própria spec são +4,6 dB.
- **Descartado:** deixar o Restaurar padrão sem a curva (o botão ficaria desabilitado com uma curva fora do plano); o leitor de valor no cabeçalho do campo ("80 Hz · +4 dB" ao lado de "Curva por frequência"): o balão já mostra o mesmo.

## 2026-11-25 — Licença: continua MIT; proteção pela marca
- **Decisão:** o código segue open source sob a MIT. A proteção contra clones vem da marca: pedido de registro da marca mista "SONIC OBSIDIAN" (nome + logo The Core, classe 9) depositado no INPI em 2026-11-25, processo nº 946031975, e a política de marca em `TRADEMARKS.md` (forks são bem-vindos com outro nome e outro logo).
- **Por quê:** o projeto ainda não foi divulgado; o objetivo é ser um projeto da comunidade para explorar e experimentar. O risco mais concreto (um clone publicado com o mesmo nome e logo) é coberto pela marca. Manter a MIT preserva a assinatura gratuita da SignPath Foundation, que exige licença aprovada pela OSI sem licenciamento duplo comercial.
- **Descartado:** PolyForm Noncommercial 1.0.0 com licença comercial à parte (estudada e preparada; perderia a SignPath gratuita, o rótulo "open source" e contribuições simples). Renda extra fica para outro momento, por outro caminho (serviços, doações), não pela licença. Estudo completo no documento "Sonic Obsidian — Licenciamento e marca" (Claude Docs).

## 2026-11-25 — Normalizar áudio por faixa (spec 046, #186): números decididos pela rodada (`agent-decided`)
- **Decisão:** janela de 45 s (era 10 s); baixar em ~4 s e subir em ~10 s (era 1 s / 8 s); estouro (nível dos últimos 3 s, com o ganho, > referência + 4 dB) baixa em ~0,7 s e recomeça a janela; silêncio de ≥ 1,5 s recomeça a janela mantendo o ganho; o Respiro só congela. Referência, teto +18 e piso continuam. A Memória da Expressividade continua Curta por padrão; o teste do bloco compara Curta e Longa com o Normalizar ligado.
- **Por quê:** no simulador, com a janela de 10 s um break de 16 s perde ~75 % do contraste e um de 32 s, todo; com 45 s e as duas saídas rápidas, guardam ~90 % e ~67 %, e a troca de faixa com pausa ainda iguala em ~30 s. Constantes, reversíveis.
- **Descartado:** janela de 30 s (break de 32 s perde ~75 %); 60 s (abertura e trocas lentas demais); LUFS/filtro K ou gating (mais código sem dado de que falta); mudar o padrão da Memória agora (afeta todos, sem teste no Windows). Custo aceito: troca alta → baixa sem pausa leva ~1 min (substitui o critério "mais da metade em 15 s" da spec 033).

## 2026-11-26 — Bloco v0.11.0 leva também o v0.12.0 (rodada, `agent-decided`)
- **Decisão:** o bloco e a release 0.11.0 juntam os dois milestones (v0.11.0: #97, #98, #99, #181, #183, #186, #188; v0.12.0: #109, #110, #111, #112, #130). As issues do v0.12.0 passam para o milestone v0.11.0 e o milestone v0.12.0 é fechado vazio; o próximo trabalho `ready` reabre o v0.12.0.
- **Por quê:** os dois estão sem issues abertas e tudo já está no `main`; a `rc/v0.11.0` sai do `main` e levaria o v0.12.0 de qualquer jeito. Deixar o v0.12.0 aberto e vazio faria uma rodada futura fechar um bloco sem nada novo. Reversível (milestones).
- **Descartado:** `rc/v0.11.0` num commit antigo só com o v0.11.0 (os commits dos dois estão intercalados no `main` e a #186, do v0.11.0, é o último); pular para 0.12.0 (a numeração segue o milestone mais antigo).
- **Fora do bloco:** o MSIX (#188, PRs #190/#194/#195) sai pelo `msix.yml` e se testa pelo guia da Store, não pelo build portátil.

## 2026-11-26 — Spec 047 (#185): detector de beat próprio, multibanda, fase pelo bumbo/caixa (rodada, `agent-decided`)
- **Decisão:** melhorar o `beat.ts` sem dependência: onsets em três bandas (grave, médio-grave ~150–400 Hz, agudo ~2–8 kHz), uma função de batida que dá peso ao grave com ataque no agudo (bumbo) e menos ao grave sozinho (nota de baixo), fase escolhida entre φ e φ + ½ período pelo padrão bumbo/caixa, e trava em ~1 s quando as bandas concordam. Casos difíceis no simulador (`hard`) viram critério de aceite. Pesquisa em `docs/research/beat/2026-11-26-detector-de-beat.md`.
- **Por quê:** o simulador reproduziu os dois erros do relato com o detector de hoje: baixo seco no contratempo trava a fase meia batida atrasada (−194 ms a 138 BPM, onde está o chimbal aberto/prato) e baixo em semicolcheias dá andamento errado (161 e 137 no lugar de 124 e 100). Os dois vêm de ouvir só os graves. Segue a decisão de 2026-11-10 (sem biblioteca) e a de 2026-11-11 (nada GPL/AGPL).
- **Descartado:** BTrack, aubio, IBT (GPL), Essentia.js (AGPL), madmom/BeatNet (modelos não comerciais, Python); realtime-bpm-analyzer (Apache-2.0, só BPM sem fase); web-audio-beat-detector, music-tempo, bpm-detective (offline); Meyda (só features, que cabem no nosso código); rede neural; downbeat e tap tempo (fora de escopo da 024). Reversível: tudo fica em `BEAT` e no simulador.

## 2026-11-26 — Spec 047 implementada: detalhes do detector (rodada, `agent-decided`)
- **Decisão:** (1) as bandas médio e agudo usam **passa-altas em cascata** (dois de 1 polo), não a diferença de dois passa-baixas: a diferença deixava o baixo vazar pela fase e era isso que dava o andamento errado no `bassline`; (2) a alternância da caixa é medida **por banda** (médio e agudo separados, somando os módulos): o bumbo também tem médio, e somar as bandas antes cancelava a caixa; (3) cada batida candidata soma as **três células** em volta (não o máximo): com o máximo, o onset dividido entre duas células de 10 ms mudava devagar com a deriva da grade e a alternância sumia a cada ~20 s; (4) no HUD e no log, `phase on` = a fase em vigor é a hipótese de melhor placar; `off` = está na outra, esperando a troca (~2 s com vantagem de 15 %); a margem é a vantagem sobre a outra hipótese; (5) travado, o pente que corrige a fase só procura a até ¼ de período da fase prevista (a meia batida é decidida pelas hipóteses, não pelo pente).
- **Por quê:** reversíveis; tudo em `BEAT` e coberto pelo `047-beat-bandas`. Os pesos ficam para ajustar com as músicas do usuário no teste do bloco.
- **Descartado:** normalizar cada banda pela média do onset dentro da curva combinada (amplificava o ruído do agudo no ambiente); mexer nos sinais do simulador (o `offbass` não tem clique no bumbo de propósito: é o caso difícil).

## 2026-11-26 — Spec 048 (#213): ordem do `Esc` e atalhos da espera do beat (rodada, `agent-decided`)
- **Decisão:** (1) com uma troca manual esperando a batida, `Esc` cancela a espera **antes** de fechar painel ou sair da tela cheia; (2) o painel `?` ganha a linha "Cancelar a troca no beat" no `Esc`; (3) sem toast ao cancelar.
- **Por quê:** o design (`fb12`, rodada de 14/11) diz só que `Esc` cancela a espera, não a ordem. A espera dura no máximo ~1,5 batida, então `Esc` nesse intervalo é desistência da troca; o `?` é a lista única de atalhos; o tracejado sumindo já é o retorno e não há texto desenhado para um toast. Reversível.
- **Descartado:** `Esc` fechar o painel primeiro e só cancelar a espera no segundo toque (a troca sairia antes do segundo toque); toast "Troca cancelada" (texto sem desenho).

## 2026-11-27 — Bloco v0.12.0 fechado com duas issues (rodada, `agent-decided`)
- **Decisão:** fechar o bloco v0.12.0 só com o detector de beat (#185, spec 047) e os ajustes do design fb12 (#213, spec 048), abaixo das ~5 issues de app da skill `rodada`.
- **Por quê:** não há nada `ready` nem `backlog` para encher o milestone (a única ideia aberta, #216, espera decisão do usuário), e o detector de beat é uma mudança grande que só se valida com música real no Windows; esperar deixaria o bloco parado sem ganho. Com dois blocos em teste, as rodadas seguintes só planejam ou corrigem bugs.
- **Descartado:** segurar o v0.12.0 até a #216 virar `ready` (depende do usuário e do desenho); juntar o v0.12.0 ao bloco v0.11.0 já em teste (o build do v0.11.0 está congelado em `rc/v0.11.0`).

## 2026-11-27 — `electron`/`vite`: ⚠️ retirado, versões mantidas (#220, `agent-decided`)
- **Decisão:** a recheca vencida (pedida para depois de 19/11) passou: `electron@45.2.3` e `vite@8.3.6` têm mais de 14 dias, sem `deprecated` e sem aviso no `npm audit`. Continuam fixadas nessas versões.
- **Por quê:** a regra só pedia esperar os 14 dias. Subir o Electron muda o Chromium do app e só se valida no Windows, então vira tarefa própria, não manutenção de registro.
- **Descartado:** subir agora para `electron` 45.3.x/`vite` 8.3.8 (sem aviso que peça; mexeria no app no meio de dois blocos em teste). `minimatch` segue aceito: o `electron-builder` 26.18.1 ainda traz o `@electron/universal` 2.

## 2026-11-27 — Sem assinatura de código nas releases do GitHub (SignPath recusou)
- **Decisão:** a SignPath Foundation recusou o projeto. Saem do repositório e do site todas as menções à SignPath: `CODE_SIGNING_POLICY.md` apagado (a pedido do usuário), créditos e links nos READMEs e no rodapé da landing, a SignPath como prestador no `PRIVACY.md` (e páginas geradas). A #189 fecha como "não planejada".
- **Consequência:** instalador e zip do GitHub seguem sem assinatura (o aviso do SmartScreen continua explicado no README e na landing); a versão da Microsoft Store é assinada pela Microsoft e passa a ser o canal sem aviso.
- **Descartado:** manter uma política de assinatura sem a SignPath (não há assinatura a descrever).

## 2026-11-27 — Pausa para medir e experimentar; branches `exp/*` (usuário)
- **Decisão:** o produto chegou perto do protótipo; a prioridade passa a ser medir e experimentar, não somar funcionalidades. Plano no Claude Docs "Sonic Obsidian — Plano de experimentos". Regras: a `main` é só produção; cada experimento vive numa branch `exp/<nome>` que nunca é mergeada, com builds de Windows sob demanda e uma issue com label `experiment` fora dos milestones; o que for aprovado volta à `main` por spec. O ciclo automático fica pausado pelo usuário até a arrumação terminar.
- **Ordem das frentes:** (0) régua de medição na `main` (reatividade, latência, desempenho com a CPU do runner anotada, tamanho, quadros de referência dos presets, modo motor puro); (1) testes só pela interface U1–U4 no Windows, antes do fork; (2) `exp/audio-fork`: bandas do MilkDrop, ponto flutuante, passo fixo com chave 30 × 60 (ritmo decidido no teste) e a velocidade do visual (#216, opção B, que mexe no mesmo lugar); (3) beat detector da spec 047 com música real; (4) peso no Electron, um corte por PR; (5) camada de interface do motor; (6) `exp/projectm-wasm` se o fork não alcançar o projectM, e motor próprio como exploração longa; (7) `exp/tauri` depois de (4) e (5).
- **Também decidido:** v0.12.0 só com correções pequenas (primeira atualização da Store); SwiftShader fica; idiomas do Chromium só en e pt-BR; padrões de Normalizar e FXAA decididos depois do U1–U4; playground de transições, vídeo VJ e performance sincronizada ficam para depois dos experimentos; branches mergeadas e `rc/*` já lançadas podem ser apagadas (mantém `rc/v0.11.0` e `rc/v0.12.0`).
- **Descartado:** Butterchurn 2.6.7 no app como experimento; remover o SwiftShader; opção A da #216 na `main` agora.
- **Fechadas depois, no mesmo dia:** bytecode V8 no processo principal só se a medição de abertura mostrar ganho; o painel de chaves A/B do fork vira opção avançada nas Configurações depois dos testes (não fica só nas branches); faixas de referência da régua = as faixas da demo do site (Uppbeat, criptografadas em `site-media/`, decifradas no CI com a chave, sem publicar) + a faixa sintética do harness; o projectM do teste do usuário (versão, fps, hard cuts) é anotado no U1–U4. Branches antigas: as três nunca mergeadas foram revisadas — `fix/133-testes-intermitentes` já entrou pela #145/#149, `docs/release-0.7.0` foi superada pelas docs seguintes e o rodapé Brasil já está no site, `claude/nifty-gates-sagdcv` teve scripts e textos da ficha da Store resgatados (#233), sem as imagens.

## 2026-11-29 — Ordem atual até os experimentos; nada privado em lugar público (usuário)
- **Ordem:** (1) a Microsoft Store publica a 0.11.0; (2) release 0.12.0; (3) `main` sem PRs abertos; (4) tradução do repositório para inglês; (5) o ciclo automático volta, adaptado e em ritmo mais lento; (6) experimentos (as frentes 0–7 da entrada de 2026-11-27), não antes de meados de dezembro. O ciclo automático continua pausado até a tradução terminar.
- **Nada privado em lugar público:** arquivos do repositório, commits, issues, PRs e comentários não levam links de documentos privados (Claude Docs, Claude Design, Notion ou outros que só o mantenedor abre) nem detalhes do ambiente de quem trabalha (caminhos locais, nomes de usuário, configuração de máquina). Documento privado é citado pelo nome, sem link. Commits, PRs, issues e comentários feitos por agentes não levam o link da sessão em que foram escritos (era útil com o repositório privado; hoje só expõe um link que ninguém mais abre); a linha `Co-Authored-By` continua. Regra em `AGENTS.md`.
- **Por quê:** o repositório é público.
- **Fora agora:** os links privados que já existem em specs, `docs/design`, `docs/research`, `PROJECT.md` e `SESSIONS.md` saem na tradução, que reescreve esses arquivos. Stubs da `queue/` adiados pelos experimentos ficam `Parked` (as rodadas não os pegam).
