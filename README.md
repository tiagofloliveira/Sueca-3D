# Sueca 3D

Uma partida de sueca em primeira pessoa num café português. Joga a solo ou convida até três amigos. A pessoa sentada à tua frente faz equipa contigo e a primeira dupla a chegar aos dez riscos ganha.

**[Descarregar o Sueca 3D 1.0 para Windows de 64 bits](https://github.com/tiagofloliveira/Sueca-3D/releases/download/v1.0/Sueca3D-Windows-1.0.zip)**

![Uma vaza de sueca vista do lugar do jogador, com o trunfo de copas e os quatro lugares à mesa](Partida.png)

## Começar a jogar

1. Extrai todo o conteúdo de `Sueca3D-Windows-1.0.zip` para uma pasta.
2. Abre `Jogar.cmd`. O motor Godot já vem incluído. Mantém as pastas `Motor` e `CafeDaBica` junto ao ficheiro.
3. Escolhe **Criar uma partida**, a tua personagem, a equipa e até dois acessórios de mesa. Para jogar a solo, clica em **Pronto** e depois em **Iniciar partida**. Os bots ocupam os lugares livres.

## Jogar com amigos

Partilha em privado o código de seis caracteres que aparece na sala. Cada convidado deve usar a mesma versão do jogo, escolher **Entrar numa partida** e introduzir o código. Quando todos clicarem em **Pronto**, o anfitrião pode iniciar a partida.

Se perderes a ligação, volta a entrar com o mesmo código no mesmo computador e perfil do Windows. Um bot joga por ti até voltares. O anfitrião precisa de manter a sala aberta.

As partidas pela Internet usam os serviços públicos de teste Nohub e Noray da foxssake.studio. A disponibilidade pode variar e as ligações não têm cifragem de ponta a ponta. Também podes escolher **Usar rede local**.

## À mesa

| Controlo | Ação |
| --- | --- |
| Clique esquerdo | Jogar uma carta ou usar um acessório |
| Botão direito premido e movimento do rato | Olhar em volta |
| F1 | Abrir ou fechar a ajuda |
| Esc | Abrir as opções de saída |

Tens 30 segundos para jogar. Se puderes, assiste ao naipe de saída. A carta que determina o trunfo fica à vista até ao fim da terceira vaza, a menos que seja jogada antes.

Consulta as [instruções completas](Instrucoes.txt) para conhecer a pontuação, as definições e os pedidos ao empregado.

## Abrir o projeto no Godot

Para trabalhar no jogo, descarrega o código do repositório, importa `project.godot` no **Godot 4.5.1** e carrega em **F5**. A cena inicial é `Menu.tscn`.
