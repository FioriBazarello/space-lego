# Space Lego — Bancada orbital

Prova de conceito 3D de voo em gravidade zero e acoplamento físico. A cena abre com dois módulos ocos de 12 kg, separados e em repouso. Os aros na frente marcam as entradas. Os quadrados nas laterais marcam as portas de acoplamento. A grade ao fundo ajuda na orientação e não tem colisão.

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
| F / R / Esc | Acoplar / reiniciar / alternar captura do cursor |

A mira fica turquesa quando identifica um alvo. Com Shift, o alvo fica fixo enquanto estiver ao alcance e o mouse continua orientando a câmera. O astronauta conserva a própria velocidade durante a manobra. Use X antes de segurar Shift para manobrar de um ponto fixo. O rodapé mostra distância, ângulo, velocidade relativa dos pontos de contato e velocidade angular relativa, cada um ao lado do seu limite.

## Teste manual reproduzível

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
```

O teste automatizado verifica o backend efetivo pelo estado físico Jolt, controles de voo e manobra, entrada e saída dos dois módulos, inércia, força fora do centro, recusas de acoplamento e reset. Também faz uma manobra completa com os controles a partir da cena inicial, empurra os dois lados da estrutura e compara a resposta à mesma força central em 12 e 24 kg. O roteiro manual complementa a suíte ao testar a operação com mouse e teclado reais, a leitura do HUD e a clareza das referências visuais.

## Decisões técnicas e limitações

- O astronauta é um `CharacterBody3D` flutuante com colisão esférica e aceleração no referencial local. A velocidade persiste ao soltar as teclas. X aplica frenagem ativa.
- Cada módulo é um `RigidBody3D` com paredes e aro formados por caixas, duas portas laterais e amortecimento linear e angular zerado. Os cliques aplicam força no ponto atingido. Shift permite controlar força central e torque separadamente, sem alterar o transform do módulo durante a manobra.
- F verifica o par compatível mais próximo. Os limites iniciais são 0,28 m, 8°, 0,32 m/s e 0,22 rad/s. O encaixe corrige somente a pose do segundo módulo, com checagens conservadoras de volume entre as peças e consultas de colisão ao longo do ajuste. É possível recusar uma configuração muito próxima de uma quina mesmo que ainda haja espaço visual.
- Após o encaixe, as formas e as malhas dos dois módulos pertencem ao mesmo corpo rígido. A massa e o centro de massa são recalculados. A inércia usa uma aproximação de cascas cúbicas e o teorema dos eixos paralelos. As velocidades do conjunto são calculadas do momento linear e angular dos corpos anteriores. O pequeno ajuste geométrico e a inércia aproximada podem alterar a energia, e os limites de encaixe restringem a magnitude desse efeito.
- A cena aceita um único acoplamento entre os dois módulos. O volume de teste é aberto, então módulos e astronauta podem sair do alcance. R restaura o cenário.
- A validação desta entrega foi executada em Linux, no modo headless. A execução gráfica com Forward+, a aparência do HUD e a experiência no Windows ainda precisam do teste manual.
