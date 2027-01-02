# MacMagazine 6.0: changelog detalhado

Comparação com a versão 5.1.4, a que está na App Store. Rascunho de 30/12/2026, montado a partir dos
commits de todas as branches. É a base para o controle interno, para orientar os beta testers e,
depois, para o texto resumido da App Store.

**Como ler:** 🆕 novidade · ✨ melhoria · 🐞 correção. O número depois de `#` é a issue no GitHub.
Quando nada é dito, o item vale para iPhone e iPad.

## Andamento da junção

Um item só chega aos testers depois que a branch dele entra na `release/v6`.

| Etapa | Branch | Assunto | Situação |
|---|---|---|---|
| 1 | `ci/xcode-cloud` | Assinatura dos builds e correção dos testes | ✅ 30/12 |
| 1 | `fix/push-shared-lazy-init` | Correção dos testes | ✅ 30/12 |
| 1 | `fix/push-preference-none-when-denied` | Notificações | ✅ 30/12 |
| 1 | `fix/widgets` | Widgets | ✅ 30/12 |
| 1 | `fix/322-remove-deleted-posts` | Notícias | ✅ 30/12 |
| 1 | `fix/news-image-load-retry` | Imagens | ✅ 30/12 |
| 1 | `fix/news-tab-retap-highlights-reset` | Notícias | ✅ 30/12 |
| 1 | `fix/348-card-columns-by-min-width` | Layout no Duo e no iPad mini | ✅ 30/12 |
| 1 | `fix/349-share-sheet-position` | Compartilhamento | ✅ 30/12 |
| 2 | `fix/272-accessibility` | Acessibilidade (traz parte do player de podcast) | ✅ 30/12 |
| 2 | `fix/search-title-and-back-flash` | Busca | ✅ 30/12 |
| 2 | `feat/webview-offline-retry` | Tela sem conexão | ✅ 30/12 |
| 2 | `fix/clear-cache-and-post-refresh` | Cache e atualização de posts | ✅ 30/12 |
| 2 | `feature/post-reader-improvements` | Leitura de posts e notificações | ✅ 30/12 |
| 2 | `feature/watch-app-improvements` | Apple Watch | ✅ 30/12 |
| 2 | `feature/search-weekly-trending` | Tendências da semana | ✅ 30/12 |
| 2 | `fix/post-page-side-strip` | Leitura de posts | ✅ 30/12 |
| 3 | `feature/offers-tab` | Ofertas e MM Live | ✅ 30/12 |
| 3 | `feature/video-player-improvements` | Vídeos | ✅ 30/12 |
| 3 | `feature/podcast-player-improvements` | Podcast | ✅ 30/12 |
| 3 | `feature/report-problem-guided-flow` | Relato de problemas | ✅ 30/12 |
| 4 | `feature/ui-visual-polish` | Visual e favoritos | ✅ 30/12 |
| 4 | `feature/mac-native-look` | App no Mac | ✅ 30/12 |

---

## 1. Interface e navegação

- 🆕 Desfoque gradual sob a barra do topo, no lugar da linha dura, em Notícias, posts, Mídias, Busca e Ajustes.
- 🆕 Opção "Apenas ícones" em Ajustes > Aparência: esconde as legendas das abas e faz a barra encolher um pouco enquanto a tela rola para baixo. Vem desligada.
- 🐞 Reordenar as abas em Ajustes > Aparência não deixa mais ícones repetidos ou trocados na barra.
- 🆕 Duas opções escuras de ícone em Ajustes > Aparência: a pasta azul e a pasta branca, ambas com fundo preto, para quem quer só o MacMagazine escuro na Tela de Início (iPhone e iPad; o Mac não permite a troca).
- 🆕 "Tamanho do texto" em Ajustes > Aparência: o app segue o tamanho definido no sistema, como sempre, ou usa um tamanho próprio, menor ou maior, também nos posts. No Mac, continua valendo o zoom do menu Visualizar.
- ✨ Texto menor nas pílulas do filtro de Notícias e das buscas recentes.
- ✨ As pílulas do filtro de Notícias ficam mais perto do botão que as abre.
- ✨ Data e autor mais próximos dos seus ícones em Notícias e Ofertas, como já era nos vídeos.
- ✨ Títulos de destaques, vídeos e podcasts com o mesmo tamanho e em negrito, também na Busca. Só o carrossel do topo de Notícias tem letra maior.
- 🆕 Títulos de posts, ofertas, vídeos e podcasts com a fonte dos títulos do site, também no player de podcast, nos widgets e no Apple Watch. O resto do app continua com a fonte do sistema.
- ✨ Tela de abertura com o logo original, de sombra suave, sobre um leve gradiente, nas versões clara e escura.
- ✨ Ícones novos para Mídias, Podcast (microfone), Reviews e Rumores.
- ✨ O ícone de compartilhar agora parece centralizado dentro do círculo.
- ✨ Sobre imagens quase pretas, o botão de três pontinhos fica com vidro escuro e pontinhos brancos, para não sumir.
- ✨ A quantidade de colunas de cards depende do espaço de cada card, e não só da largura da tela. No iPhone Duo e no iPad mini, os títulos deixam de ser cortados (#348).
- ✨ Cards ao lado de um destaque preenchem a altura da linha, sem sobra em branco, e mostram o título inteiro quando há espaço.
- ✨ No iPad, o título de Notícias tem o mesmo tamanho do de Mídias. Antes ele não encolhia e ficava por cima dos cards.
- ✨ No iPad com barra lateral, o título da tela acompanha a categoria escolhida.
- 🆕 No iPad, barra de menus completa: seções, busca, favoritos, ações do post e do podcast, com atalhos de teclado.
- 🆕 No iPad, zoom do conteúdo pelo menu (Ampliar, Reduzir e Tamanho Real).
- 🐞 Trocar para a aba Mídias não rola mais a lista de vídeos ou de podcasts para o topo. Como nas outras abas, isso só acontece ao tocar de novo na aba já aberta.
- 🐞 A folha de compartilhamento não fica mais fora de lugar ao voltar de outro app, como o Instagram (#349).

**Para testar:** claro e escuro, letras grandes, iPhone Duo aberto e fechado, iPad com a barra lateral
aberta e fechada, e compartilhar nos Stories e voltar ao app.

## 2. Notícias

- 🐞 Posts apagados no site também somem do app, inclusive dos favoritos (#322).
- 🐞 Posts que deixam de ser destaque no site voltam ao card normal (#322).
- 🐞 Imagens de posts novos não ficam mais presas na rodinha: o app tenta de novo sozinho e ao ser reaberto.
- 🐞 Tocar de novo na aba Notícias também leva o carrossel de destaques ao primeiro card.
- ✨ Rolagem mais fluida em Notícias, sobretudo para quem tem muitos posts guardados: os posts mais antigos entram na lista sem interromper o movimento.
- 🐞 Os posts antigos continuam carregando no fim da lista mesmo quando uma das categorias já não tem mais posts.
- 🐞 A prévia que aparece ao segurar um card não mostra mais o post anterior enquanto o novo carrega.
- 🆕 O MM Live aparece como um destaque no topo de Notícias ("Acompanhe o evento da Apple!", com a marca "AO VIVO"), e não mais como uma aba.
- 🐞 O MM Live aparece já na primeira abertura, mesmo depois de mais de um dia sem usar o app.
- ✨ Posts de ofertas saíram da lista, dos filtros e dos destaques de Notícias e ganharam uma aba própria.

**Para testar:** abrir o app depois de horas fechado, com posts novos, e ver se todas as imagens
carregam. O MM Live só aparece em dia de evento.

## 3. Leitura de posts

- 🆕 Puxar o post para baixo recarrega a página, com indicação do progresso.
- 🆕 Tela "Sem conexão" em português, com o botão "Tentar novamente", no lugar do erro técnico em inglês.
- ✨ Quando a conexão volta, o post carrega sozinho.
- 🐞 Posts abertos por um link dentro de outro post agora têm os botões de favoritar e compartilhar.
- 🐞 Posts abertos por link ou pela Busca passam a contar como lidos.
- ✨ Dá para favoritar posts antigos abertos por link: o app busca e guarda o post.
- 🐞 O cabeçalho do site não pisca mais ao abrir um post.
- 🐞 O post ocupa a largura toda da tela. Antes, sobrava uma faixa vazia de um dos lados: à direita no iPhone em pé, à esquerda no iPad (#369).
- 🐞 Uma página que não terminou de carregar é carregada de novo, em vez de ficar em branco. Vale também para o Instagram.
- ✨ No iPad, a janela de comentários acompanha o zoom do app.
- 🐞 "Ver comentários do post" responde ao primeiro toque, mesmo logo depois de rolar rápido até o fim.

**Para testar:** abrir um post em Modo Avião, religar a conexão e esperar; seguir links de post em
post e voltar; favoritar um post bem antigo; rolar rápido até o fim e tocar logo
em "Ver comentários do post"; ver se sobra alguma faixa vazia nas laterais, em pé e
deitado.

## 4. Ofertas

- 🆕 Aba **Ofertas**, logo depois de Notícias (na barra lateral, no iPad).
- 🆕 **Posts:** as ofertas publicadas no site.
- 🆕 **Feed:** as ofertas rápidas do MM Ofertas, com botão para compartilhar o produto e o link.
- 🆕 Contador de novos posts de ofertas na aba. Dá para desligar em Ajustes > Posts > Ofertas.
- ✨ Sem conexão, o Feed mostra as últimas ofertas já carregadas.

**Atenção:** quem tinha personalizado a ordem das abas volta à ordem padrão, para a aba nova aparecer.

**Para testar:** o contador some ao abrir a aba; compartilhar uma oferta do Feed; abrir Ofertas sem
conexão.

## 5. Busca

- 🆕 **Tendências da semana:** os cinco posts mais vistos entre os publicados nos últimos 7 dias.
- 🆕 **Busca completa de vídeos:** encontra os vídeos de todo o canal, desde 2009, e não só os mais recentes (os cortes do podcast ficam de fora, como na lista). Em Tudo aparecem até 20 vídeos, e no filtro Vídeos, todos.
- 🆕 **Filtros nos resultados:** Tudo, Posts, Vídeos e Podcasts. Posts e Podcasts fazem uma busca própria no site e encontram itens que não aparecem em Tudo.
- ✨ **Ordem dos resultados igual à do site:** os mais relevantes primeiro, com mais peso para os posts recentes. Em Tudo, os vídeos ficam intercalados, e o que só existe no aparelho vai para o fim.
- ✨ O campo de busca fica sempre visível no topo, e o teclado só abre com um toque nele.
- ✨ A aba já abre pronta, com o campo e as tendências no lugar, sem nada se mexer na tela.
- ✨ Buscas recentes com novo alinhamento, e "Limpar" pede confirmação.
- ✨ O teclado some quando a busca começa, ao rolar, ao tocar fora ou ao escolher uma busca recente.
- ✨ Posts abertos pela Busca têm botão de favoritar.
- ✨ No iPad, a tela de busca abre assim que o campo da barra lateral é tocado.
- 🐞 Os vídeos abrem no primeiro toque e podem ser reabertos.
- 🐞 Fim dos espaços vazios entre os resultados, no lugar de episódios do podcast que também eram destaque e de posts com vídeo.
- 🐞 Tocar numa busca recente, ou em Buscar no teclado, começa a busca na hora, sem 2 segundos de espera.
- 🐞 Sem conexão, resultados antigos igualmente relevantes aparecem do mais novo para o mais antigo, e não mais em ordem aleatória.
- 🐞 O site recebe exatamente o que foi digitado: "fones de ouvido", por exemplo, era procurado só como "fone".
- 🐞 Tocar o primeiro podcast a partir da Busca não derruba mais o app (iOS 26.1 ou superior).

**Para testar:** ir direto à Busca ao abrir o app, procurar um episódio antigo e tocá-lo; abrir um
vídeo, fechar e abrir o mesmo de novo; trocar de filtro e apagar o texto, que volta para Tudo.

## 6. Vídeos

- ✨ A lista já traz os vídeos de todo o canal de uma vez e continua disponível sem conexão.
- 🆕 Vídeos em até 4K, conforme a tela e a velocidade. O limite é 1080p quando o iOS marca a conexão como cara (o comum na rede celular) e 480p no Modo de Dados Reduzidos.
- 🆕 Barra vermelha no card mostra até onde o vídeo foi visto. Um vídeo terminado recomeça do início.
- 🆕 Opção "Ver no YouTube".
- ✨ Legendas opcionais e desligadas por padrão, com controle no próprio player.
- 🐞 Os vídeos abrem no primeiro toque, mesmo antes de o player terminar de carregar.
- 🐞 Vídeos retomados do meio não abrem mais congelados.
- 🐞 Um vídeo pausado, avançado e fechado é retomado do ponto novo, e não de onde foi pausado.
- 🐞 O erro de rede não pisca mais na primeira vez que a lista carrega.
- 🐞 Miniaturas trocadas no YouTube são atualizadas no app.
- 🐞 Vídeos apagados ou tornados privados no YouTube saem do app, inclusive dos favoritos.
- ✨ Um vídeo em tela cheia dá lugar ao post aberto por um link, widget ou notificação, e às seções escolhidas no menu do iPad e do Mac. Na janela flutuante, ele continua tocando.
- ✨ Visualizações, curtidas e duração mais bem agrupadas no card.

**Problemas conhecidos:** desligar a legenda no meio do vídeo pode deixar a última frase na tela.
No primeiro vídeo depois de instalar o app, a legenda pode aparecer mesmo desligada; reabrir resolve.
Uma única vez, depois de tocar um podcast, um vídeo novo abriu pausado, com o áudio de outro ao fundo;
a nova versão do player deve ter resolvido isso, a confirmar no iPhone.

**Para testar:** vídeos em Mídias, na Busca e dentro de posts; Wi-Fi e rede celular; fechar um vídeo
no meio e retomar.

## 7. Podcast

- ✨ Player redesenhado: data acima do título, controles mais altos e botões de favoritar e compartilhar maiores.
- ✨ Lista de capítulos com mais contraste e espaço.
- 🆕 Tocar e segurar o mini player mostra "Fechar player".
- 🆕 Barra de progresso no card de cada episódio.
- ✨ O ponto do episódio também é salvo ao trocar de episódio, ao fechar o app, ao terminar e quando o sistema pausa o áudio, como numa ligação.
- 🆕 No iPad, botão de fechar no player e na lista de capítulos.
- 🐞 As abas não são mais recriadas quando o mini player aparece.
- 🐞 A capa do podcast aparece na Tela Bloqueada e na Central de Controle.
- 🐞 No iPad com a barra lateral aberta, o mini player não encosta mais na barra nem na borda da tela.

**Para testar:** pausar pela tela bloqueada, pela Central de Controle e pelo fone; encerrar o app com
um episódio tocando e reabrir; deixar um episódio chegar ao fim.

## 8. Notificações

- ✨ O post de uma notificação abre dentro da aba Notícias, com voltar, favoritar e compartilhar, e não mais numa tela isolada. Vale também para links do site, widgets e o atalho do ícone.
- ✨ Notificações recebidas com o app aberto ficam na Central de Notificações.
- ✨ A lista de notícias é atualizada a cada notificação aberta, e não só na primeira.
- 🐞 Com as notificações negadas no iOS, a preferência do app mostra "Nenhum".

**Para testar:** tocar em notificações com o app fechado, em segundo plano e aberto; tocar em uma
segunda notificação com outro post já aberto.

## 9. Favoritos

- 🆕 Botão "Limpar os favoritos", com confirmação. Limpa só a lista que está na tela.
- ✨ O menu de três pontinhos diz "Favoritar" ou "Remover favorito", e não só "Favorito".
- ✨ Mensagens próprias quando não há favoritos, conforme a lista. Vale também para Ofertas.
- 🆕 Favoritos iguais no iPhone e no Apple Watch (veja a seção 11).

## 10. Widgets

- 🐞 O widget pequeno não fica mais travado sem conteúdo, e os exemplos voltaram à galeria, sempre com os posts mais recentes (#340, #385).
- 🆕 Tamanho extragrande, com cinco posts (exige o iOS 27).
- 🆕 Opções ao editar o widget: mostrar ou esconder a imagem e colocá-la à esquerda. Sem imagens, cabem mais posts nos tamanhos grande e extragrande.
- ✨ Logo do MacMagazine redesenhado a partir dos arquivos originais, com contorno liso e a sombra de volta, nos modos claro e escuro. Vale também para o Apple Watch, as boas-vindas e a escolha do ícone em Ajustes.
- ✨ Ícone do app retocado: sombra suave como no logo original, fundo preto neutro no modo escuro e letras mais legíveis no modo tingido.
- ✨ Datas fixas ("Hoje, 13:30"), que não ficam desatualizadas entre uma atualização e outra.

**Para testar:** todos os tamanhos, com e sem imagem.

## 11. Apple Watch

- ✨ Posts formatados: título completo, negrito, subtítulos, listas numeradas e citações. Anúncios de produtos, posts relacionados e conteúdos incorporados ficam de fora.
- 🆕 Posts mais antigos carregam no fim da lista.
- 🆕 Compartilhar e favoritar ao segurar um post da lista e no fim da leitura.
- 🆕 Favoritos sincronizados com o iPhone, nos dois sentidos.
- 🆕 Handoff: o post visto no relógio pode ser aberto no iPhone.
- 🆕 Puxar a lista ou girar a Digital Crown no topo atualiza os posts.
- ✨ Resposta visual e vibração ao pressionar um post.
- 🐞 Imagens que falham ao carregar são tentadas de novo.
- ✨ O VoiceOver lê cada post como um único botão, com ações.

**Para testar:** favoritar no relógio e conferir no iPhone, e o contrário; abrir pelo Handoff.

## 12. Mac (chips da Apple)

- 🆕 Visual de app nativo: barra lateral translúcida até o topo e sem a barra de título.
- 🆕 Textos, cards e posts maiores por padrão, com zoom pelo menu.
- 🆕 Janela centralizada na primeira vez, que depois lembra tamanho e posição.
- 🆕 Ajustes em janela própria, que acompanha a altura de cada área, sem sobras nem rolagem quando o conteúdo cabe na tela.
- 🆕 Barra de menus completa, com atalhos para todas as seções (incluindo Ofertas) e menu Ajuda, que também abre o relato de problemas.
- 🆕 Vídeos do YouTube em 1080p (antes, 360p).
- ✨ Tela cheia sem faixa sobre os títulos.
- ✨ Dicas ao parar o ponteiro sobre os botões.
- 🆕 Arrastar um card leva o link do post para outros apps.
- ✨ O player de podcast cresce a partir do mini player, e a barra de espaço toca e pausa.
- ✨ Comentários maiores, que sobem do rodapé da janela.
- ✨ A janela segue o tema escolhido no app.
- ✨ Vídeos centralizados na janela, com os controles junto deles.

**Limite conhecido:** no Mac, os vídeos param em 1080p.

**Para testar:** redimensionar, tela cheia, fechar e reabrir, atalhos dos menus e troca de tema; trocar
de seção pelo menu Ir com um vídeo aberto e depois tocar um podcast.

## 13. Acessibilidade

- 🐞 O VoiceOver não lê mais o menu escondido do site antes do título do post (#272).
- 🐞 O botão de favoritar anuncia o estado correto (#272).
- ✨ O VoiceOver lê o título do episódio no player e no mini player (#272).
- ✨ Botões pequenos do player com área de toque maior (#272).
- ✨ Cards de notícias e destaques crescem com letras grandes (#272).
- ✨ Com letras grandes, vídeos e podcasts mostram a duração no mesmo estilo e no mesmo canto do modo padrão (#272).
- ✨ Os controles do player de podcast, a escolha de velocidade e os capítulos acompanham o tamanho da letra (#272).
- 🐞 O título do episódio não aparece mais cortado no player e no mini player com letras grandes (#272).
- 🐞 O ícone de compartilhar cresce junto com a estrela (#272).
- ✨ Durações e períodos de assinatura lidos em português (#272).

**Pendente:** os rótulos dos cards de vídeo ainda não são ideais.

## 14. Ajustes, cache e suporte

- ✨ "Limpar cache do app" tem duas opções:
  - **Limpar cache local** apaga listas e páginas guardadas e mantém os favoritos. O ponto em que vídeos e podcasts não favoritos pararam também se perde.
  - **Redefinir ajustes do app** pede confirmação, apaga favoritos, personalizações e buscas recentes e volta às telas de boas-vindas. A assinatura é mantida.
- ✨ As listas recarregam sozinhas depois da limpeza.
- ✨ Listas vazias ou com erro têm um visual melhor e o botão "Tentar novamente".
- 🐞 A data de vencimento da assinatura é a informada pela App Store, e reembolsos são reconhecidos mesmo com o app aberto.
- 🐞 A assinatura não se perde mais quando os ajustes de outro aparelho chegam pelo iCloud.
- ✨ "Recuperar compra" e compras que esperam aprovação agora mostram o resultado, e os preços são sempre os da App Store.
- ✨ Cache de imagens limitado a 200 MB, e o das páginas é limpo toda semana.
- 🐞 O registro interno do app não cresce mais sem limite (chegou a 11 MB num iPhone).
- 🆕 Relato de problemas guiado: o que aconteceu, em que tela (incluindo Ofertas) e com que frequência, com um diagnóstico anexado e sem dados sensíveis.
- 🆕 "Classificar na App Store" em Ajustes > Sobre.
- 🆕 Atalhos para as redes sociais do MacMagazine em Ajustes > Sobre.
- ✨ Texto sobre o projeto de código aberto centralizado em Ajustes > Sobre.

**Atenção:** "Redefinir ajustes do app" apaga os favoritos de verdade, e isso pode chegar aos outros
aparelhos pelo iCloud.

## 15. Bastidores

Não interessa aos testers nem à App Store.

- Builds gerados na conta do MacMagazine, sem o Bitrise, e projeto preparado para o Xcode Cloud.
- Estatísticas no novo projeto do Firebase, sem o histórico do antigo.
- Chave própria do MacMagazine para o YouTube.
- Correção dos testes automáticos que derrubavam a verificação.
- Parte do visual dos posts passou para o `app.css` do site e já vale também para a 5.1.4.

---

## Ainda sem confirmação em aparelho

Conferir antes do beta externo:

- [ ] Vídeos em 4K no iPhone (imagem muito boa na 6.0.0.6; resolução exata não medida).
- [x] Barra de progresso dos podcasts, incluindo tela bloqueada, Central de Controle e fones (sem problemas na 6.0.0.6).
- [x] Correção do travamento ao abrir a Busca, visto durante o desenvolvimento (sem problemas na 6.0.0.6).
- [ ] Imagens que falham: player de podcast e Apple Watch.
- [x] Mac: rodadas finais (vídeo centralizado, controles e restauração da janela), sem problemas na 6.0.0.6 pelo TestFlight.
- [x] Favoritos entre o Apple Watch e o iPhone, nos dois sentidos (6.0.0.6).
- [ ] Redefinir ajustes: efeito nos outros aparelhos pelo iCloud.
- [x] Relato de problema: envio completo por e-mail (6.0.0.6).
- [x] Notificações (6.0.0.6).
