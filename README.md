# Estande

App de iPhone para avaliar a uniformidade do estande de milho ou soja ao longo da linha. Você aponta para a base de cada planta, o LiDAR marca o ponto, e o app calcula média, desvio, CV, duplas, falhas e a população por hectare.

A tela de medição segue a lógica do app Medir da Apple: um círculo no centro, um botão para soltar o ponto, a linha e a distância entre um ponto e o seguinte.

O texto do app está em português do Brasil. Ele foi feito para o iPhone 17 Pro Max (com LiDAR) e também aceita digitação na trena, para conferir ou para um aparelho sem LiDAR.

## O que você precisa

- Um Mac com o Xcode mais recente, instalado pela App Store. O iPhone 17 Pro Max pede a versão atual do Xcode, a mesma que acompanha o iOS do aparelho.
- Um Apple ID gratuito. Não precisa pagar o programa de desenvolvedor para instalar no seu próprio iPhone.
- O iPhone desbloqueado, com cabo que transmita dados (não só carga).
- Uns 20 minutos na primeira vez. O Xcode é grande e a primeira instalação no iPhone pede alguns “sim”.

Não é preciso criar uma conta paga, nem ativar iCloud, notificação ou qualquer capacidade extra.

## 1. Levar o projeto para o Mac

Copie a pasta inteira do projeto para o Mac (AirDrop, pendrive ou o download do repositório). Não separe os arquivos: o Xcode precisa da pasta `EstandeUniforme` e do arquivo `EstandeUniforme.xcodeproj` juntos.

## 2. Abrir o projeto certo

1. Abra a pasta no Finder.
2. Dê dois cliques em **EstandeUniforme.xcodeproj**. O ícone é azul, com uma régua.
3. Não use Arquivo → Novo projeto. O app já está pronto.

Na primeira abertura o Xcode pode indexar os arquivos por um minuto. Espere a barra de progresso do topo terminar.

## 3. Entrar com o Apple ID

1. No Xcode, abra **Xcode → Settings** (em alguns Macs o menu está como **Ajustes**).
2. Aba **Accounts** (**Contas**).
3. Clique no **+**, escolha **Apple ID** e entre com o e-mail e a senha que você usa no iPhone.
4. Feche a janela.

Se a Apple pedir um código de verificação, use o código que chegar no iPhone.

## 4. Escolher o time e, se precisar, trocar o identificador

O projeto vem sem time de assinatura de propósito. Quem instala escolhe o próprio Apple ID. Nenhuma capacidade paga está ligada.

1. No lado esquerdo, clique no ícone azul **EstandeUniforme** (o primeiro item, o projeto).
2. No centro, em **TARGETS**, clique em **EstandeUniforme** (não clique em EstandeUniformeTests).
3. Abra a aba **Signing & Capabilities** (**Assinatura e Capacidades**).
4. Deixe **Automatically manage signing** marcado.
5. Em **Team** (**Equipe**), escolha o seu nome com **Personal Team** ou **Equipe pessoal**.
6. Confira que não há outras capacidades na lista (nada de iCloud, Push Notifications, App Groups). Se alguma aparecer, não adicione.

O identificador do app é `app.estandeuniforme.campo`. Dá para trocar, e convém trocar se o Xcode disser que ele já está em uso:

1. Na mesma aba, em **Bundle Identifier**, apague e escreva algo só seu, em letras minúsculas, sem espaço e sem acento. Exemplo: `app.estandeuniforme.joao`.
2. Se for rodar os testes no iPhone (passo opcional lá embaixo), abra o alvo **EstandeUniformeTests** e use o mesmo identificador com `.tests` no fim, por exemplo `app.estandeuniforme.joao.tests`, e o mesmo Team.

Não mude o nome do alvo nem apague arquivos.

## 5. Preparar o iPhone

Faça isto uma vez.

1. No iPhone, abra **Ajustes → Privacidade e Segurança**.
2. Role até **Modo de Desenvolvedor** e ligue.
3. O iPhone pede para reiniciar. Confirme e, depois que ligar, confirme de novo que quer ativar o modo.
4. Conecte o cabo no Mac. Desbloqueie o iPhone.
5. Se aparecer **Confiar neste computador?**, toque em **Confiar** e digite o código do iPhone.

Se **Modo de Desenvolvedor** não aparecer: conecte o iPhone, abra este projeto no Xcode e tente instalar uma vez (passo 6). O item costuma surgir depois disso. Aí você liga, reinicia e instala de novo.

## 6. Instalar no iPhone

1. No topo do Xcode, ao lado do botão de play (triângulo), clique no nome do aparelho de destino.
2. Escolha o **seu iPhone**, pelo nome. Não escolha um simulador se a ideia é medir com a câmera.
3. O iPhone precisa estar desbloqueado.
4. Clique no botão de play, ou use o menu **Product → Run** (**Produto → Executar**).
5. A primeira compilação demora. Quando terminar, o app **Estande** abre no iPhone.

Se o Xcode pedir para ativar o modo de desenvolvedor de novo, aceite e repita o play depois do reinício.

Dá para olhar as telas sem o iPhone: no mesmo menu de destino, escolha um simulador de iPhone e aperte play. A câmera não funciona no simulador. Use **Digitar espaçamentos**.

## 7. Confiar no desenvolvedor, se o app não abrir

Se o ícone aparece e o iPhone diz que o desenvolvedor não é confiável:

1. **Ajustes → Geral → VPN e Gerenciamento de Dispositivo** (em alguns iPhones o nome é só **Gerenciamento de Dispositivo**).
2. Toque no seu Apple ID, em “App de desenvolvedor”.
3. Toque em **Confiar** e confirme.

Na primeira medição com a câmera, toque em **Permitir** quando o iPhone pedir a câmera. O GPS só é pedido se você ligar **Gravar localização**. Pode negar: a medição funciona sem GPS.

## 8. A conta gratuita expira em 7 dias

Com Apple ID gratuito, o app assinado no iPhone vale cerca de **7 dias**. Depois disso ele deixa de abrir.

Para renovar: conecte o iPhone no Mac, abra este projeto e aperte play de novo. Não apague o app se quiser conservar as amostras. O play normalmente substitui o app e mantém os dados.

Se o iOS já tiver removido o app, as amostras somem junto. Se os números importam, exporte o CSV antes de completar a semana (botão **Exportar CSV** no resultado).

Uma conta paga do Apple Developer Program (cerca de US$ 99 por ano) tira esse limite de 7 dias. O caminho usual é o TestFlight:

1. Entre no programa em [developer.apple.com](https://developer.apple.com).
2. No Xcode, com o iPhone desconectado do play, use **Product → Archive**.
3. Na janela que abrir, **Distribute App → App Store Connect**.
4. No site App Store Connect, aba TestFlight, libere o build para você.
5. Instale o app TestFlight no iPhone e baixe o Estande por lá.

Um build de TestFlight dura cerca de 90 dias. O app em si não muda: a diferença é só a forma de instalar.

## Como usar no talhão

1. Abra **Estande**. Na aba Avaliar, escolha um atalho (Milho · 45 cm, Milho · 90 cm ou Soja · 45 cm) ou digite o seu número.
2. O alvo pode ser em **centímetros** (o Xref da plantadeira) ou em **plantas por metro**. Os dois são a mesma coisa: plantas por metro = 100 ÷ Xref em cm.
3. O espaçamento entre linhas começa em 45 cm. Ajuste se a sua linha for outra.
4. Olhe o quadro **Se o alvo se cumprir**. Ele mostra a população que essa regulagem deveria dar. Com milho, alvo 30 cm e linha 45 cm, deve aparecer cerca de **3,33 plantas/m** e **74.074 plantas/ha**. Se esses números estiverem aí, a conta da tela está certa.
5. O nome do talhão é opcional. O GPS também. Ligue **Gravar localização** só se quiser a coordenada na amostra.
6. Toque em **Medir com a câmera**.
7. Na primeira vez, uma orientação pede para mapear o chão. Mova o iPhone devagar, de lado, até ela sumir. Não cubra o LiDAR: são os pontos pretos ao lado das câmeras, atrás do aparelho. Capa grossa em cima deles atrapalha.
8. Caminhe ao lado da linha, não em cima das plantas. Aponte o círculo branco para a **terra na base do colmo**, não para a folha.
9. Quando o círculo estiver em cima da base, toque no **+**. Um marcador verde fica no ponto.
10. Vá para a próxima planta e toque de novo. Aparece a linha e a distância, em centímetros.
11. A distância é a **horizontal**, no plano do solo. Inclinar o telefone não estica a medida. Se o toque pegar um pouco alto, um traço fino mostra a projeção até o chão.
12. Errou o ponto: **Desfazer**. Quer começar o trecho de novo: **Reiniciar**.
13. No iPhone com LiDAR, o botão de grade no topo mostra a malha que o sensor está vendo. Serve para conferir se o chão foi mapeado. Pode deixar desligado.
14. O painel de cima vai atualizando média, CV, porcentagem de normais, plantas por metro e a leitura (ótimo, bom, regular ou insatisfatório).
15. Marque pelo menos duas plantas para poder concluir. Abaixo de 10 espaçamentos o app avisa que o CV oscila. Avaliações de semeadora ficam mais estáveis com **25 espaçamentos ou mais**, se a linha permitir.
16. Toque em **Concluir amostra**. O resultado abre na hora e fica gravado neste iPhone, na aba **Histórico**.

Se o iPhone não tiver LiDAR, a câmera ainda tenta um plano estimado e avisa que é menos preciso. Prefira **Digitar espaçamentos**: é o mesmo cálculo, com os centímetros da trena.

Para sair no meio sem gravar, toque em **Sair**. Se já houver pontos, o app pede confirmação.

## Como ler o resultado

Xref é o espaçamento alvo.

| Classe | Regra |
| --- | --- |
| Dupla | até metade do Xref (inclui planta múltipla, junta demais) |
| Normal | acima da metade e até uma vez e meia o Xref |
| Falha | acima de uma vez e meia o Xref |

Exemplo com Xref de 30 cm: dupla até 15 cm, normal acima de 15 até 45 cm, falha acima de 45 cm. O valor exatamente no limite de cima do normal (45 cm nesse exemplo) ainda é normal. O valor exatamente na metade (15 cm) é dupla.

A leitura do estande usa a porcentagem de espaçamentos normais, com uma casa decimal:

- acima de 90%: **ótimo**
- de 75% a 90%: **bom**
- de 50% até menos de 75%: **regular**
- abaixo de 50%: **insatisfatório**

90,0% é bom. 90,1% é ótimo. 75,0% é bom. 50,0% é regular.

Outros números da tela:

- **Média** e **desvio padrão**. O desvio é o amostral, o mesmo do DESVPAD.A do Excel (divide por n − 1). Com um espaçamento só, o desvio é zero.
- **CV**: desvio dividido pela média, em porcentagem.
- **Comprimento**: soma dos espaçamentos, da primeira à última planta.
- **Plantas/m**: 100 dividido pela média em centímetros. É o inverso da média, para comparar com o alvo em plantas por metro.
- **População/ha**: plantas por metro × 10.000, dividido pelo espaçamento entre linhas em metros.
- O gráfico **Ao longo da linha** mostra cada espaçamento na ordem, com a cor da classe. A linha verde tracejada é o alvo. As outras duas são os limites de dupla e de falha.
- A **Distribuição** junta os espaçamentos em faixas.

O botão de informação (i) na tela inicial explica o mesmo critério, para consultar no campo sem este arquivo.

## Exportar a planilha

No resultado, toque em **Exportar CSV** (ou no ícone de compartilhar no topo). Dá para mandar para Arquivos, Mail ou WhatsApp.

O arquivo está em UTF-8, com separador **ponto e vírgula** e decimal com **vírgula**, para abrir no Excel em português. A primeira tabela tem uma linha por espaçamento (`ordem`, `espacamento_cm`, `classe`). Depois de uma linha em branco vem o resumo (`media_cm`, `cv_percent`, `populacao_por_hectare`, e o resto).

A classe sai como `normal`, `dupla` ou `falha`, sem acento, para não quebrar fórmula. Dupla inclui a múltipla.

## Testes da conta (opcional)

Quem quiser conferir a matemática no Xcode, sem ir ao campo:

1. No topo, escolha um simulador de iPhone.
2. Menu **Product → Test** (atalho ⌘U).

Os testes cobrem os limites de dupla, normal e falha, a média, o desvio, o CV, a população, os cortes de ótimo/bom/regular/insatisfatório, o histograma e o CSV. Eles não usam a câmera.

## Se algo der errado

**“Signing for EstandeUniforme requires a development team”.** Falta o Team no passo 4. Escolha o Personal Team.

**“Failed to register bundle identifier”** ou identificador indisponível. Troque o Bundle Identifier para um texto só seu, como no passo 4. Tem que ser único no mundo para a Apple.

**O iPhone não aparece na lista.** Desbloqueie a tela, use outro cabo (alguns só carregam), toque em Confiar, e no Mac abra o app Finder para ver se o iPhone é reconhecido. Cabo solto é a causa mais comum.

**“Untrusted Developer” / desenvolvedor não confiável.** Passo 7.

**O Xcode diz que o aparelho precisa de uma versão mais nova do Xcode.** Atualize o Xcode pela App Store e abra o projeto de novo. Não crie outro projeto.

**A compilação fala de perfil ou de “provisioning”.** Confira o Team, a internet (a Apple registra o identificador na hora) e se o Bundle Identifier não tem espaço nem acento.

**A câmera fica preta ou o ponto não gruda.** Saia para um trecho com terra ou palha visível, mapeie o chão de novo e não tampe o LiDAR. Solo muito liso, molhado como espelho, ou coberto por folha fechada, falha mais. Nesse trecho, use a trena e **Digitar espaçamentos**.

**Toquei no lugar errado.** Desfazer tira o último ponto. Reiniciar zera a linha atual, sem apagar amostras já concluídas.

## Limitações

- O LiDAR do iPhone é bom para diagnóstico de estande no campo. Não substitui uma trena de laboratório quando o número precisa ser o de um laudo.
- A malha falha com pouca textura, movimento rápido demais, ou o sensor coberto.
- O GPS, quando ligado, é o de uso normal do iPhone: serve para achar o talhão, não para centímetro.
- As amostras ficam só neste iPhone. Não há sincronização na nuvem. O CSV é a cópia para levar ao computador.
- Conta gratuita: reinstalar pelo Xcode a cada 7 dias.
- A população usa plantas por metro = 1 ÷ média. Não usa “número de plantas ÷ comprimento”, que conta as duas pontas e fica um pouco maior. Os dois critérios estão separados de propósito, para a população bater com o alvo em plantas por metro.
- A classe de cada espaçamento segue Kurachi e colaboradores (o critério usual de avaliação de semeadora no Brasil). A faixa ótimo/bom/regular/insatisfatório é a leitura prática definida para este app, pelos cortes de 90%, 75% e 50% de espaçamentos normais.
- O app fica em pé (retrato).
- Este ambiente não tem Xcode nem iPhone, então o projeto não foi executado num aparelho. Ele foi escrito para compilar no Xcode, no simulador e no iPhone. A parte de câmera só faz sentido no aparelho; no simulador a tela oferece a digitação.
