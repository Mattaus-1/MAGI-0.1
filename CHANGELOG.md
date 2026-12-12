# Histórico

## Atualização MAGI 0.1 — 2026-12-12

- Abertura agora avança automaticamente para o formulário de login ao terminar o ciclo de 6,4 segundos. Tecla para pular e sincronização entre monitores preservadas; modo procedural também conclui automaticamente.

- Última célula azul alinhada ao canto inferior esquerdo, na última fila do CASPER·3; a onda de recuperação parte desse ponto.

- Estado azul restaurado permanece por 1,3 segundo antes da conclusão, um segundo a mais que a duração anterior.

- Qualidade da recuperação: textos escaláveis sem rasterização intermediária, contornos com amostragem adicional limitada e scanlines mais leves. Prévia Full HD a 30 fps e captura estática em 4K.
- Recuperação azul agora tem uma única origem na célula sobrevivente do CASPER·3: percorre suas ramificações, cruza as conexões MAGI e só depois alcança os outros núcleos. Removida a dissolução simultânea e independente dos blocos vermelhos.
- Invasão MAGI redesenhada com ramificações retangulares, bordas pretas grossas, recortes azuis e trilhas de dados, conforme a linguagem dos circuitos invadidos do anime. Removida a textura uniforme de grade fina. Prévia MP4 com captura determinística.
- Três núcleos MAGI preservados: corrupção da direita para a esquerda por rotas de circuito irregulares e ramificadas, deixando somente uma célula azul intacta no CASPER·3 ao atingir 99%. Barra azul fixa em 1% durante a corrupção; depois, recuperação rápida em 600 ms. Mantida a espera pela prontidão real antes de confirmar 100% e revelar o desktop.
- Login SEELE substituído por fundo preto e emblema NERV vetorial vermelho no canto superior esquerdo. Cabeçalho decorativo e linhas removidos; campo PASSWORD centralizado e controles reais de sessão/energia mantidos, agora em vermelho NERV.
- Painel de energia agora alcança o limite superior em todos os canais e muda de verde para vermelho, mantendo o estado crítico por 450 ms antes da segunda cena. Escalas âmbar e geometria inclinada preservadas.
- Primeira cena da abertura substituída pelo painel ENERGY OBSERVATIONAL DATA, com barras verdes inclinadas ascendentes, segmentos âmbar e escalas diagonais, inspirado em 2:45–2:47 da referência. Segunda cena e sincronização por teclado preservadas; recurso pré-renderizado continua em 30 fps.
- Cena de falha simplificada para DANGER / ERROR em vermelho e preto, com cortes diretos entre os cartões, conforme o trecho 0:16–0:18 da referência. DANGER inclui selos ALERT brancos nos cantos e inscrições de perigo em japonês. Removidos diagnósticos e painéis auxiliares do alerta.
- Mantidos o bloqueio inicial de cinco segundos, a recuperação por teclado/clique e o retorno automático após nove segundos. Cartões em cache e máscara CRT estática evitam redesenho contínuo da tela inteira.
- Exportação da prévia com tempo determinístico e verificação de imagem para evitar quadros vazios durante sobrecarga do sistema.

## Correções após 0.1 — 2026-12-09

- Waybar oculta temporariamente durante a recuperação MAGI da sessão, sem reiniciar a barra nem interromper a verificação de prontidão. Visibilidade restaurada na conclusão, Escape ou encerramento por sinal.
- Verificada cobertura Full HD em DP-3 e HDMI-A-1, com restauração das camadas originais após a prévia.

## MAGI 0.1 — 2026-12-08

- Abertura pré-renderizada em 1440×1080, H.264 a 30 fps, preservando as ondas e a mistura procedural original; decodificador liberado ao abrir o login. Renderizador original mantido como alternativa se o módulo multimídia falhar.
- Teste com o greeter real em dois monitores Full HD: mistura passou de cerca de 5,7 fps para 30 fps em ambos, sem intervalos acima de 100 ms durante 24 segundos. Instaladores incluem `qml6-module-qtmultimedia`.
- Corrigidas pausas artificiais nas prévias: captura com temporizador preciso, pixels brutos e compressão de imagens após o loop de renderização.
- Exportador MP4 quadro a quadro com 25 fps constantes e duração de 6,4 segundos.

- Mistura das ondas ampliada com duas deformações rotativas móveis, produzindo nós assimétricos em uma área maior e por mais tempo, conforme a referência 0:11–0:13.

- Ondas ultrapassam o ponto central e se entrelaçam suavemente antes de se separar, com deslocamentos de fase entre os contornos.

- Curvas da segunda parte da abertura convergem até se tocar no centro, permanecem unidas brevemente e voltam a se separar em um ciclo suave.
- Prévia animada inclui o ciclo completo de aproximação, contato e afastamento.

- Glitch local ligeiramente mais visível: deslocamento de 5–14 px, faixas de 4–10 px e recuperação um pouco mais longa, mantendo alvos e intervalos aleatórios.

- Glitch naturalizado: alvo local sem espelhamento, intervalos e duração variáveis, intensidade decrescente e posições diferentes a cada falha.
- Removidos os cortes fixos, a troca literal de caracteres e o deslocamento do emblema completo.

- Glitch analógico breve no SEELE: faixas deslocadas, rastro âmbar e corrupções do título, com pausa ao ocultar o login.
- Efeito restrito ao emblema: o campo de senha não é capturado pelas texturas nem sofre deslocamento.
- Prévia animada aproximada dos olhos e do glitch, preservando a velocidade real.

- Login SEELE refinado: proporções sem distorção, contornos em resolução nativa e brilho âmbar contido.
- Pupilas animadas por nós de cena, com geometria estática em cache e pausa quando o login está encoberto.
- Tipografia PASSWORD e transição de foco do campo ajustadas, preservando o formulário mínimo.

## Em desenvolvimento — 2026-12-07

- Abertura redesenhada em proporção 4:3, com cinco traçados de ruído coerente, nomes verticais de canais, faixas vermelhas largas e varredura vermelha.
- Campo com contornos em U, linhas horizontais verdes/vermelhas e grandes contadores, conforme a referência em tela cheia.

- Abertura e estado visual da autenticação sincronizados entre engines independentes do SDDM, sem persistir senhas.
- Instaladores incluem QtCore.Settings; teste de integração com dois monitores lógicos.

- Abertura mais dinâmica: fase 3× mais rápida, atualização de até 30 fps, pulsos em duas direções e grade com deslocamento e deformação pulsante.
- Geometria de cada traçado calculada uma vez e reutilizada nas três passadas de brilho.

- Carregador fixado em cada monitor por título e regra de saída, com conclusão sincronizada.
- Duração mínima ampliada para 5 segundos, preservando a espera pela prontidão real.

- Diagrama de recuperação também no SDDM durante a autenticação, com a mesma composição na sessão.
- Pré-carregamento de Chrome sem janela e Kitty em workspace oculto, reutilizando os lançadores existentes.
- Verificações concorrentes e prontidão explícita: nenhuma falha é apresentada como 100%.
- Prévia com log separado, modo de preparação sem cobertura e timeout explícito.

- Abertura substituída por traçados psicográficos e grade de campo animada, inspirados no trecho 0:09–0:10 de Evangelion UI, Sound Designed.
- Mantido o avanço somente por tecla e a pausa das animações após fechar a abertura.

- Carregador da sessão com diagrama MAGI: corrupção vermelha, recuperação em azul e conclusão a 100% antes de revelar o desktop.
- Preparação real da sessão e conclusão visual sincronizadas, com saída de emergência preservada.

- Widgets laterais removidos do login: painéis MAGI, gráficos, log, BlackArch, globo e leituras decorativas.

- Login reduzido a PASSWORD e campo de senha, com envio por Enter e conta automática do SDDM.
- Paleta Amber CRT consistente na abertura, login e alerta, com preto absoluto, #FF9900, #FF6600 e #CC7700.
- Scanlines estáticas e brilho discreto, sem temporizadores de redesenho da tela inteira.
- Atualização do instalador para copiar e verificar também theme.conf.

- Alerta de erro mais intenso, com ícones vetoriais de perigo em cascata e faixa DANGER contínua.
- ERROR maior, triângulos centrais e os três sistemas MAGI em rejeição.
- Entrada mais rápida, mantendo os 5 segundos de bloqueio inicial.
- Textos e ícones em camadas reutilizáveis e retorno automático resistente a atrasos de renderização.
- Gravação das prévias sem bloquear a animação durante a codificação do GIF.

## 1.0.0 — 2026-12-06

- Interface SEELE com identificação 01, formulário em português e seletor de sessão.
- BlackArch em caracteres animados e globo terrestre com rotação.
- Abertura de terminal com avanço por tecla.
- Alerta emergencial com bloqueio inicial de 5 segundos, retomada manual e retorno automático.
- Carregamento sob demanda e pausa das animações quando ocultas.
- Instalador para Debian 13, atualização com backup, prévia e testes de interface.
- Galeria com capturas da versão final e animações.

Baseado no tema sddm-magi-Evangelion de DesmondZ01 / desmonk.
