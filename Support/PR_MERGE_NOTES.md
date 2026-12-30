# Notas para os PRs (ler antes de abrir ou mesclar)

## `feature/video-player-improvements` (legendas do player e "Ver no YouTube")

Conferido em 22/12/2026, em 26/12/2026 e em 27/12/2026, simulando o merge desta branch com cada branch local (sem alterar nada).

| Branch | Arquivo em comum | Resultado do merge |
|---|---|---|
| `fix/search-title-and-back-flash` | `SearchView.swift` | sem conflito |
| `fix/348-card-columns-by-min-width` | `SearchView.swift` | sem conflito |
| `fix/349-share-sheet-position` | `MenuButton.swift` | sem conflito |
| `fix/272-accessibility` | `GlassCardView.swift`, `MenuButton.swift`, `MMWebViewUserScripts.swift` | sem conflito |
| `fix/news-image-load-retry` | `GlassCardView.swift` | sem conflito |
| `feature/post-reader-improvements` | `MMWebView.swift`, `SearchView.swift`, `MainView+*.swift` | sem conflito |
| `feature/search-weekly-trending`, `feature/offers-tab` | `SearchView.swift`, `MainView+*.swift` | sem conflito |
| `feat/webview-offline-retry` | `MMWebView.swift` | sem conflito |
| `feature/ui-visual-polish` | `MMWebView.swift`, `SearchView.swift`, `VideosView.swift`, `VideoDBExtensions.swift` | sem conflito |
| `fix/clear-cache-and-post-refresh` | `VideosView.swift`, `MMWebView.swift`, `MMWebViewUserScripts.swift` | **1 conflito**, em `VideosView.swift` |

As demais branches não têm arquivos em comum. O projeto juntado não foi recompilado depois da versão
atual das legendas: compilar e rodar os testes após cada merge.

### Como resolver o conflito em `VideosView.swift`

Manter as linhas das duas branches, **nesta ordem**:

```swift
        )
        .optionalCaptions()
        .reliableVideoOpening(api: viewModel.youtube)
        .id(ObjectIdentifier(viewModel))
        .overlay {
            if isAwaitingVideos {
                loadingCover
            }
        }
```

O `.overlay` é o spinner do primeiro carregamento (sem ele, a mensagem de erro de rede pisca antes de
os vídeos aparecerem). Depois do merge, testar também "Limpar cache": deve aparecer o spinner e então
a lista.

A ordem importa. O `.id` recria o player depois de "Limpar cache". Se `.optionalCaptions()` ou
`.reliableVideoOpening(api:)` ficar abaixo dele, o player novo não é encontrado: a legenda volta a
aparecer sem botão para desligar e toques em vídeos voltam a se perder, sem nenhum erro de compilação.

### Depois de qualquer merge que mexa em `VideosView`, `SearchView` ou `MMWebView`

Testar num aparelho com iOS 27 um vídeo pela aba Vídeos, um pela Busca e um dentro de um post. Todos
devem começar sem legenda (a não ser que o usuário já a tenha ativado) e ter **⋯ → Legendas** no
player.

Testar também: abrir o app, ir direto para Mídias e tocar num vídeo na hora (ele deve abrir assim que
o player carregar); na Busca, **depois de já ter passado por Mídias**, abrir um vídeo com um só toque,
fechar e tocar nele de novo; e abrir um vídeo pela Busca com um podcast tocando (o podcast deve pausar).
Vídeos já começados devem continuar de onde pararam, sem abrir congelados.

### Como a abertura dos vídeos funciona

O pacote `Libraries` manda cada vídeo ao player uma única vez e ignora erros. Por isso, um toque feito
antes de o player carregar se perdia, e tocar de novo no mesmo vídeo não fazia nada. O `VideoOpener`
(`VideosLibrary/Sources/Videos/Player/`) acompanha cada toque até o vídeo começar, por até 10 segundos,
e o reenvia quando a tentativa do pacote não tinha como funcionar. A Busca deve usar
`$api.selectedVideo` direto: uma cópia local da seleção impede reabrir o mesmo vídeo.

A aba Vídeos e a Busca têm players separados e **não podem dividir a seleção**. A Busca deve receber
`videosViewModel.searchYouTube` (4 lugares, em `MainView+tabbar.swift` e `MainView+sidebar.swift`). Com
`videosViewModel.youtube` compila igual, mas o player escondido da outra aba abre o mesmo vídeo junto, e
no iPhone pode ser preciso tocar várias vezes. O simulador não mostra essa falha.

Ao retomar um vídeo do meio, o WebKit às vezes congela no ponto salvo: diz que está tocando, já com tudo
carregado, mas o tempo não anda, e parece que o vídeo abriu pausado. Visto no iPhone (iOS 27.3.1) e no
simulador. O `MMWebViewUserScripts.unfreezeYouTube` percebe isso em meio segundo e dá pause e play, o que
destrava. Quem o instala nas abas Vídeos e Busca é o `.optionalCaptions()`.

Só no simulador, `MMWebViewUserScripts.hideUnplayableCodecs` esconde AV1 e VP9 do YouTube: o simulador
diz que toca os dois, mas não abre AV1 e congela em VP9 ao retomar do meio. O script não entra no app
dos aparelhos.

### Barra de progresso nos thumbnails

A barra vermelha usa o ponto que o pacote já salva (`VideoDB.current`) ao pausar, fechar ou terminar o
vídeo. O cálculo está em `PlaybackProgress` e o desenho em `PlaybackProgressBar`
(`MacMagazineUILibrary/Cards/`). Faltando até 10 segundos (ou 10% de um vídeo curto), o vídeo conta como
assistido: barra cheia, e o próximo toque o abre do início.

Para abrir do início, o ponto salvo **não** é apagado: o `VideoOpener` avisa a página do player
(`startNextCueFromBeginning(of:)`) logo antes de o pacote enviar o vídeo. Zerar `current` no
`onChange` da seleção não funciona, porque o pacote já leu o valor. Testar: deixar um vídeo terminar,
tocar nele de novo (deve começar do zero) e abrir um vídeo pela metade (deve continuar de onde parou).

**Podcasts:** a mesma barra, na `feature/podcast-player-improvements` (seção no fim deste arquivo).

### Como as legendas funcionam

O WebKit do iOS 27 copia a legenda do YouTube para o player nativo como uma faixa `forced`, sem botão
para desligar. `MMWebViewUserScripts.optionalYouTubeCaptions` troca essa faixa por uma legenda comum,
que o player sabe ligar e desligar. O `MMWebView` instala o script nos posts. O player das abas é do
pacote externo `Libraries`, então o app o instala pelo lado de fora
(`VideosLibrary/Sources/Videos/Player/OptionalCaptions.swift`). Atualizações do pacote, do iOS ou do
YouTube podem quebrar isso.

**Problema conhecido:** ao desativar a legenda no meio do vídeo, a última frase às vezes continua
parada na tela. Três tentativas de correção por script não resolveram (uma delas deixava a legenda
correndo com o menu em "Desativadas"), por isso nenhuma ficou no código.

**Outro comportamento intermitente (visto uma vez no simulador, 23/12/2026):** um vídeo abriu com a
legenda correndo apesar de o menu marcar "Desativadas". Fechar e reabrir o vídeo resolveu.

## `feature/podcast-player-improvements` (player de podcast e barra de progresso nos episódios)

**O PR de vídeos entra primeiro.** Esta branch contém a `feature/video-player-improvements` inteira
(merge `f22a9649`), porque a barra dos episódios usa o `PlaybackProgress` e o `PlaybackProgressBar` de
lá. Aberto antes, o PR de podcast levaria junto todas as mudanças de vídeos. Se a branch de vídeos
receber commits novos, trazê-los para cá antes de abrir o PR.

Conferido em 27/12/2026, simulando o merge com cada branch local (sem alterar nada). Além do conflito
de `VideosView.swift` descrito acima, há dois. As demais branches não têm conflito.

| Branch | Arquivo | Como resolver |
|---|---|---|
| `feature/ui-visual-polish` | `PodcastView.swift` | Ficar com a versão dela (`Section { podcastCards } footer: …`) e, dentro de `podcastCards`, trocar `loadPodcast(item)` por `loadPodcast(item, using: modelContext)`, apagando o `seek(to: item.current)` da linha seguinte |
| `fix/news-image-load-retry` | `MiniPlayerView.swift` | Nos imports, manter `MacMagazineUILibrary` e dispensar `SwiftData` |

### Como o ponto do episódio é salvo

Só o `PodcastPlayerManager` salva `PodcastDB.current`, por meio do `PodcastProgressTracker`. As telas
não salvam nada: chamam `loadPodcast(_:using:)`, que já continua do ponto salvo, e `close()`. **Não
chamar `seek(to:)` depois de `loadPodcast`**: num episódio terminado, isso o levaria de volta ao fim.

O ponto é salvo ao pausar (no app, na tela bloqueada, na Central de Controle, no fone ou pelo próprio
sistema, como numa ligação), ao trocar de episódio, quando um vídeo começa, ao fechar o player, ao
encerrar o app, ao terminar e a cada 30 segundos de reprodução (intervalo escolhido para não
sobrecarregar o iCloud). Menos de 1 segundo ouvido não conta.

No fim, é salva a duração informada pelo feed, e não a do áudio: em episódios antigos o áudio é de 7 a
19 segundos mais longo, e um ponto além da duração do feed faria a barra sumir. Um episódio terminado
recomeça do zero, mas mantém a barra cheia até tocar de verdade.

Um episódio antigo aberto pela Busca não está no banco local (só os das páginas já carregadas estão).
Ele passa a ser gravado quando o ponto é salvo pela primeira vez, e por isso aparece também na lista de
Podcast, na posição da sua data.

### Mini player e a Busca

O mini player não pode ficar num `if` em volta do `TabView`: ao tocar o primeiro episódio, todas as
abas eram recriadas e, com a Busca ativa, o app caía. Na `feature/search-weekly-trending`, que põe o
campo no topo, o app não caía, mas o campo sumia e virava uma lupa; a mesma correção resolve (testado
no simulador). O `PodcastMiniPlayerModifier` usa `tabViewBottomAccessory(isEnabled:)`, que exige iOS
26.1. No iOS 26.0 vale o código antigo, ainda sujeito à queda. O `#available` pode sair se o app passar
a exigir iOS 26.1.

### Testar depois do merge

- Abrir o app, ir direto à Busca, procurar "MacMagazine no Ar #650" e tocar no episódio: o app não pode
  cair, e o texto da busca deve continuar no campo.
- Pausar pela tela bloqueada, pela Central de Controle e pelo fone, e conferir a barra do episódio.
- Encerrar o app com o episódio tocando e reabri-lo: a barra deve estar no máximo 30 segundos atrás.
- Deixar um episódio terminar (barra cheia) e tocar nele de novo (deve recomeçar do zero).
- Abrir um vídeo com um podcast tocando: o podcast pausa e o ponto dele é salvo.
