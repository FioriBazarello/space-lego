# Space Lego — Bancada orbital

A PoC 02 acrescenta construção e propulsão ao protótipo 3D de voo em gravidade zero e acoplamento físico. A cena principal abre com três módulos ocos de 3 m e 12 kg, separados e em repouso. A cena `scenes/test_world.tscn` continua disponível para repetir os testes da PoC 01 com dois módulos. Os aros na frente marcam as entradas. Os quadrados nas laterais marcam as portas de acoplamento. A grade ao fundo ajuda na orientação e não tem colisão.

## Executar

Use a edição padrão da **Godot 4.7.2 estável** (build `ed1daf0bf`, usada na validação). No Windows, importe `project.godot` no gerenciador de projetos e pressione **F5**. O renderizador configurado é **Forward+** com Vulkan. O projeto usa **Jolt Physics** e não depende de assets externos ou plugins.

Pelo terminal, na raiz do projeto:

```sh
godot --editor --path .
```

No Windows, use o executável da Godot disponível no seu PATH ou indique seu caminho completo.

## Controles

| Entrada | Ação |
| --- | --- |
| W/A/S/D, Espaço/Ctrl | Transladar para frente, esquerda, trás, direita, cima e baixo no referencial da câmera |
| Mouse, Q/E | Pitch e yaw com o mouse, roll com Q/E |
| X | Frear a translação do astronauta |
| Mouse esquerdo/direito | Empurrar/puxar no ponto atingido pela mira |
| Segurar Shift com um módulo na mira | Fixar o alvo e redirecionar os comandos de translação para forças centrais no módulo |
| Setas e Q/E com Shift | Aplicar torque de pitch, yaw e roll no módulo |
| X com Shift | Frear a translação e a rotação do módulo |
| F / R / Esc | Acoplar / reiniciar / alternar captura do cursor em voo livre |
| B | Entrar ou sair da construção |
| 1 / 2 na construção | Selecionar motor / painel |
| T / clique esquerdo / Delete na construção | Girar 90° / instalar / remover equipamento na mira |
| G em voo livre | Mudar o grupo do motor na mira ou operar o painel a até 1,6 m |
| Manter 1–6 no painel | Acionar um ou mais grupos simultaneamente |
| G / Esc no painel | Sair do painel e desligar os comandos |
| Esc na construção | Cancelar e voltar ao voo |

A mira fica turquesa quando identifica um alvo. Com Shift, o alvo fica fixo enquanto estiver ao alcance e o mouse continua orientando a câmera. O astronauta conserva a própria velocidade durante a manobra. Use X antes de segurar Shift para manobrar de um ponto fixo. O rodapé mostra distância, ângulo, velocidade relativa dos pontos de contato e velocidade angular relativa, cada um ao lado do seu limite.

## Teste manual da PoC 02

1. **Painel e grade.** Entre no módulo livre pelo aro. Use B e 2 e mire na parede interna do fundo. Observe as dimensões 2 × 3, pressione T e confira 3 × 2. Instale com clique esquerdo quando o preview estiver verde. Mire perto de um canto para conferir o preview vermelho. Esc devolve o voo.
2. **Configuração simétrica.** Saia pela abertura e circule até o exterior da parede do fundo, no lado oposto ao aro. Use B e 1. Na mesma fileira, instale dois motores em posições espelhadas ao redor do centro. Posicione também o painel próximo ao plano de simetria. Volte pelo aro, freie com X, mire no painel e pressione G. Mantenha 1 brevemente e solte. Observe a aceleração, o giro reduzido e a velocidade que persiste ao soltar. A distribuição do painel também afeta o centro de massa.
3. **Configuração assimétrica.** Pressione G para sair mantendo a deriva local, freie em relação ao módulo com pulsos de voo e volte aos motores. Use B e Delete para remover um motor. Saia da construção, mire em um motor e pressione G para mudar seu grupo. Instale outro motor em uma face perpendicular e teste os dois grupos juntos no painel. Observe as leituras linear e angular.
4. **Acoplamento.** Use a mira, Shift, teclas de manobra e F para aproximar as portas laterais. Evite instalar motores nas faces que vão se encostar. Instale um motor em outro módulo, acople-o e confira que o painel passa a acionar esse motor. Antes do acoplamento, seu motor deve ficar inativo. Repita com o terceiro módulo usando uma porta livre. R restaura o cenário.

Na grade, a célula apontada é o canto de menores índices do retângulo **já girado**. As chapas têm 18 cm. A máscara exige suporte em toda a célula e bloqueia células da abertura, cantos sem suporte e a região central das portas externas laterais. O grid mantém o passo de 25 cm inclusive nas faces internas. A colisão tridimensional usa caixas orientadas e admite 1 mm de tolerância em cada lado da caixa consultada. O motor aplica 1.000 N na direção **−Z local**, em oposição à exaustão +Z. A rotação no plano mantém essa direção, indicada pelas setas nas laterais do motor.

## Regressão manual da PoC 01

Abra `scenes/test_world.tscn` e pressione **F6** antes de seguir o roteiro abaixo.

1. **Voo.** Use W/A/S/D e Espaço/Ctrl, solte os comandos e observe a deriva e a leitura em m/s. Teste pitch, yaw e roll. Com a câmera girada, acelere novamente e verifique que a direção acompanha a câmera. Use X para parar.
2. **Interior.** Reinicie e aponte para o centro de uma abertura frontal. Aproxime-se com W e use X para dosar a entrada. Continue até a parede do fundo e verifique se ela impede a passagem. Saia com S. Repita no outro módulo.
3. **Força e torque.** Reinicie, mire perto de um canto do aro de B e pressione o botão esquerdo por um instante. Observe o deslocamento e a rotação de B enquanto A fica parado. Solte e verifique que B continua em movimento. Use o botão direito sobre a face visível para testar a força no sentido oposto.
4. **Manobra e acoplamento.** Reinicie e pressione F para confirmar a recusa por distância. Mire no aro de B, segure Shift e volte a mirar entre os módulos, com a grade reta. As setas e Q/E giram B, e os controles de voo o deslocam. Comece corrigindo o yaw de B com a seta para a direita, seguido de torque oposto ou X para reduzir o giro. Depois mova B para baixo, em direção à câmera e para a esquerda, usando toques curtos e X entre os ajustes. Acompanhe os números no HUD e use F quando as portas estiverem prontas. Se o HUD indicar uma trajetória obstruída, recue um pouco, corrija a orientação e tente de novo.
5. **Estrutura.** Solte Shift, mire em cada módulo e empurre. Os dois devem se mover solidários sob o mesmo corpo de 24 kg. Para comparar com o módulo isolado, use o mesmo comando de translação em pulsos iguais com Shift, começando em repouso. A resposta ao impulso central deve cair pela metade. Reinicie com R e confirme o retorno à configuração inicial.

## Verificação automatizada

Na raiz do projeto, importe os scripts, execute a cena principal e rode a suíte com passo fixo de 60 Hz:

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 --quit-after 120
godot --headless --fixed-fps 60 --script tests/acceptance.gd
godot --headless --fixed-fps 60 --script tests/ship_acceptance.gd
```

O teste automatizado verifica o backend efetivo pelo estado físico Jolt, controles de voo e manobra, entrada e saída dos dois módulos, inércia, força fora do centro, recusas de acoplamento e reset. Também faz uma manobra completa com os controles a partir da cena inicial, empurra os dois lados da estrutura e compara a resposta à mesma força central em 12 e 24 kg. O roteiro manual complementa a suíte ao testar a operação com mouse e teclado reais, a leitura do HUD e a clareza das referências visuais.

A suíte da PoC 02 testa grade, máscaras, raycast, colisões 3D, massa e acoplamento, grupos simultâneos, perda de foco, remoção e propulsão Jolt. Os casos de empuxo usam passo fixo de 1/60 s. O motor centralizado parte do repouso em uma grade de teste ímpar de 11 células, ainda com 25 cm por célula. Foram medidos 16,129 m/s² para 62 kg e 1.000 N, dentro de 0,1 m/s² do esperado, com rotação inferior a 0,001 rad/s. Na mesma massa, o caso excêntrico mediu 0,026036 rad/s após um passo, com torque calculado de 96,775 N·m e tolerância de 0,001 rad/s.

## Exportar para Windows

Com o template oficial de exportação Godot 4.7.2 instalado, selecione **Windows x86_64** no menu de exportação do editor ou rode:

```sh
godot --headless --export-release "Windows x86_64" /caminho/Space-Lego-PoC-02.exe
```

O executável tem o pacote embutido. Abra-o em Windows x64 com suporte a Vulkan para o renderizador Forward+.

## Decisões técnicas e limitações

- O astronauta é um `CharacterBody3D` flutuante com colisão esférica e aceleração no referencial local. A velocidade persiste ao soltar as teclas. X aplica frenagem ativa.
- Cada módulo é um `RigidBody3D` com paredes e aro formados por caixas, duas portas laterais e amortecimento linear e angular zerado. Os cliques aplicam força no ponto atingido. Shift permite controlar força central e torque separadamente, sem alterar o transform do módulo durante a manobra.
- F verifica o par compatível mais próximo. Os limites iniciais são 0,28 m, 8°, 0,32 m/s e 0,22 rad/s. O encaixe corrige somente a pose do segundo módulo, com checagens conservadoras de volume entre as peças e consultas de colisão ao longo do ajuste. É possível recusar uma configuração muito próxima de uma quina mesmo que ainda haja espaço visual.
- O acoplamento mantém um corpo rígido composto. Massa e centro de massa incluem os cascos e os equipamentos. A inércia soma cascas cúbicas aproximadas e caixas de equipamento com o teorema dos eixos paralelos. O tensor usa a diagonal nos eixos do corpo, o que aproxima a resposta em arranjos assimétricos. O encaixe calcula a velocidade com os momentos dos corpos anteriores. Alterações instantâneas de massa em construção preservam a velocidade da origem do corpo e o giro, uma aproximação sem transferência de momento com um inventário físico.
- Ao operar o painel, o astronauta mantém a pose relativa de onde iniciou a interação. O acompanhamento usa movimento com varredura e encerra o controle em caso de obstrução. Ao soltar o painel, a velocidade inicial de voo é a velocidade local da estrutura.
- Portas livres permitem conexões sucessivas na cena de três módulos. A PoC 02 mantém o escopo de acoplamento da etapa anterior, com conexões permanentes até o reset. O volume de teste é aberto, então módulos e astronauta podem sair do alcance. R restaura o cenário.
- A validação automatizada usa Godot em Linux. A validação interativa em Windows fica no roteiro manual.
