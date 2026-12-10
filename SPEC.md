# Projeto espacial — especificação da prova de conceito

**Versão:** 0.1  
**Status:** Escopo inicial para implementação  
**Destinatário:** Codex

## 1. Contexto

O jogo final será um simulador 3D de engenharia e sobrevivência espacial. Após uma colisão em órbita de outro planeta, um astronauta deverá recuperar módulos e equipamentos, reconstruir sua nave e reunir propulsão e combustível suficientes para retornar para casa.

O público-alvo é semelhante ao de Factorio, Satisfactory e Barotrauma: jogadores interessados em sistemas interdependentes e resolução de problemas. A direção de longo prazo inclui simulação orbital real, mas ela não faz parte desta primeira entrega.

**Princípio de design:** profundidade na resolução de problemas, evitando complexidade operacional desnecessária.

## 2. Objetivo da POC

Validar a experiência de movimentar-se em gravidade zero, interagir fisicamente com módulos soltos e conectá-los para formar uma estrutura rígida.

Ao final, o jogador deverá conseguir flutuar até um módulo, manobrá-lo e acoplá-lo a outro. A estrutura resultante deverá continuar interagindo fisicamente com o ambiente.

Não implementar o jogo completo nem antecipar sistemas futuros.

## 3. Stack

- Godot 4.x estável (usar a versão instalada/disponível e documentá-la).
- GDScript com tipagem estática explícita nas interfaces e na lógica principal.
- Jolt Physics como backend de física 3D, verificando a configuração efetiva do projeto.
- Forward+ como renderizador inicial.
- PC/Windows como plataforma inicial de teste.
- Git para versionamento.
- Geometria provisória criada na própria Godot; Blender poderá ser utilizado posteriormente.
- Não utilizar C#, .NET ou C++ nesta etapa. GDExtension é uma possibilidade futura, condicionada às necessidades de simulação e profiling.

## 4. Cenário de teste

Criar uma única cena 3D de teste, com gravidade global zero, iluminação suficiente, referências visuais simples para orientação e dois módulos independentes próximos ao jogador. Utilizar primitivas, materiais simples e contraste visual. Não exigir assets externos.

Os módulos devem começar separados, em repouso e em posições que permitam testar aproximação, interação e acoplamento. Não incluir planeta ou movimentação orbital.

## 5. Requisitos funcionais

### RF-01 — Astronauta em primeira pessoa

- Câmera em primeira pessoa com movimentação nos seis graus de liberdade (6DOF): translação em três eixos e rotação em três eixos.
- Movimentação relativa à orientação do astronauta, sem eixo vertical global obrigatório.
- Aceleração e inércia perceptíveis: soltar os controles não deve interromper instantaneamente o deslocamento.
- Colisão física com os módulos; o jogador não pode atravessar paredes sólidas.
- Disponibilizar uma ação explícita de frenagem para facilitar os testes. Não confundir essa assistência com arrasto ambiental permanente.
- Sensibilidade, aceleração e limites operacionais devem ser configuráveis.

### RF-02 — Módulos físicos

- Criar uma cena reutilizável de módulo cúbico oco, acessível por uma abertura.
- Usar RigidBody3D com formas de colisão simples e compostas representando as paredes; não usar um collider cúbico sólido que bloqueie o interior.
- Cada módulo deve ter massa, posição, orientação, velocidade linear e velocidade angular próprias enquanto estiver solto.
- Os módulos devem responder a forças, torques e colisões, sem gravidade ou amortecimento ambiental artificial significativo.
- O astronauta deve conseguir entrar e sair do módulo pela abertura.

### RF-03 — Interação e manobra

- Permitir selecionar um módulo próximo usando a direção da câmera (raycast ou equivalente).
- Permitir aplicar forças ao módulo selecionado para deslocá-lo e, quando aplicadas fora do centro de massa, rotacioná-lo.
- A interação deve respeitar a física: não movimentar continuamente corpos dinâmicos alterando diretamente seus transforms.
- Permitir ajustar a posição e orientação relativas de dois módulos de forma controlável.
- Exibir indicação visual simples do alvo e do estado da interação.

### RF-04 — Acoplamento rígido

- Definir pontos de acoplamento compatíveis nos módulos (por exemplo, Marker3D), com posição e orientação locais explícitas.
- Permitir acoplar módulos somente quando os pontos estiverem suficientemente próximos, alinhados e com velocidade relativa suficientemente baixa.
- A tolerância de distância, ângulo e velocidade deve ser configurável.
- Permitir um pequeno ajuste de alinhamento no momento da conexão; não teleportar módulos distantes nem ignorar interpenetrações relevantes.
- Após o acoplamento, os módulos devem manter posição e orientação relativas sob forças e colisões normais de teste.
- A massa total e a resposta à aplicação de forças devem considerar os dois módulos.
- Evitar zerar arbitrariamente velocidades ou introduzir energia excessiva na conexão.
- A representação física poderá utilizar uma junta rígida ou um corpo rígido composto. Escolher a solução mais simples que cumpra os critérios e registrar suas limitações.
- Não implementar resistência de chapas, parafusos individuais ou um sistema de montagem detalhado nesta etapa.

## 6. Controles provisórios

Os controles abaixo são propostas para teste, não decisões definitivas de UX. Definir ações no Input Map, sem espalhar teclas físicas pelos scripts.

| Entrada | Ação |
|---|---|
| W/A/S/D | Translação frente/esquerda/trás/direita |
| Espaço/Ctrl | Translação vertical local |
| Mouse | Pitch e yaw |
| Q/E | Roll |
| X | Frenagem do astronauta |
| Botão esquerdo/direito | Aplicar força de empurrar/puxar ao módulo apontado |
| F | Solicitar acoplamento dos pontos compatíveis próximos |
| R | Reiniciar cenário de teste |
| Esc | Liberar/capturar cursor |

Mostrar os controles na tela. Caso seja necessário alterar o mapeamento para tornar a manobra viável, documentar a alteração.

## 7. Arquitetura mínima

Usar composição de cenas e scripts da Godot. Estrutura sugerida (adaptável ao projeto existente):

```text
project.godot
scenes/
  test_world.tscn
  astronaut.tscn
  module.tscn
scripts/
  astronaut_controller.gd
  module.gd
  docking_port.gd
  docking_controller.gd
README.md
```

Responsabilidades:

- `AstronautController`: entrada, orientação, movimentação e frenagem.
- `Module`: representação física reutilizável do módulo e seus pontos de conexão.
- `DockingPort`: transform local e identificação do ponto de conexão.
- `DockingController`: validação e execução do acoplamento.
- `TestWorld`: configuração e reinicialização do cenário.

Utilizar `_physics_process` e, quando adequado, `_integrate_forces` para operações relacionadas à física. Manter parâmetros de ajuste exportados no Inspector. Evitar dependências globais desnecessárias, abstrações genéricas, ECS próprio, event bus e frameworks externos.

A arquitetura futura separará coordenadas orbitais globais de alta precisão da física local. Não implementar essa separação agora, mas evitar acoplar desnecessariamente as regras de conexão a posições absolutas do mundo.

## 8. Ordem de implementação

1. Configurar projeto, backend de física, Input Map e cena de teste.
2. Implementar e testar astronauta 6DOF.
3. Criar módulo reutilizável oco e validar colisões, acesso interno e inércia.
4. Implementar seleção e aplicação de forças aos módulos.
5. Implementar pontos de conexão, validação de alinhamento e acoplamento rígido.
6. Adicionar HUD mínimo de controles/estado, reset e instruções de execução.
7. Executar os testes de aceitação e corrigir os problemas encontrados.

## 9. Critérios de aceitação

- [ ] O projeto abre e a cena principal executa sem erros de script.
- [ ] O jogador consegue transladar e rotacionar nos seis graus de liberdade.
- [ ] A movimentação preserva inércia quando não há comando de aceleração ou frenagem.
- [ ] O jogador consegue entrar e sair dos dois módulos e colide com suas paredes.
- [ ] Os módulos podem ser deslocados independentemente e continuam em movimento após cessar uma força.
- [ ] Uma força aplicada fora do centro de massa produz rotação observável.
- [ ] É possível aproximar e alinhar os módulos utilizando somente os controles disponibilizados ao jogador.
- [ ] O acoplamento é recusado quando distância, alinhamento ou velocidade relativa estão fora das tolerâncias.
- [ ] Após conexão válida, aplicar força em qualquer módulo movimenta a estrutura resultante sem separação ou oscilação excessiva.
- [ ] A estrutura conectada apresenta resposta compatível com a massa combinada (comparar com módulo isolado sob a mesma força).
- [ ] O cenário pode ser reiniciado para repetir os testes.
- [ ] O README documenta versão da Godot, execução, controles, decisões técnicas e limitações conhecidas.

Utilizar testes manuais reproduzíveis para a interação 3D. Sempre que viável, verificar também a carga do projeto e erros de scripts via execução headless. Não afirmar que testes interativos passaram se não puder executá-los.

## 10. Fora do escopo

- Simulação orbital, planeta, gravidade planetária, coordenadas globais e floating origin.
- Oxigênio, sobrevivência, pressurização e filtros.
- Eletricidade, tubulações, tanques, combustível e redes de infraestrutura.
- Motores instaláveis e sistema de propulsão veicular.
- Inventário, coleta de recursos e instalação genérica de equipamentos.
- Desacoplamento, chapas e parafusos como componentes individuais.
- Danos, resistência estrutural e deformação.
- Narrativa, progressão e condição de vitória.
- Multiplayer, salvamento, interface elaborada e arte final.
- C++, GDExtension e otimizações antecipadas.

## 11. Instruções para o Codex

Implementar exclusivamente o escopo acima. Se houver um repositório existente, inspecioná-lo e preservar suas convenções e arquivos relevantes antes de alterar o projeto. Se estiver vazio, inicializar um projeto Godot mínimo.

Priorizar uma experiência jogável e iterável sobre uma arquitetura teoricamente completa. Não adicionar dependências, funcionalidades ou sistemas futuros sem necessidade demonstrável. Dimensões, massas, intensidade de forças e tolerâncias são parâmetros provisórios para ajuste durante os testes; não tratá-los como requisitos definitivos de design.

Ao concluir, entregar o código funcional, uma cena de teste executável, README e um resumo das decisões de implementação, testes efetivamente realizados, limitações e requisitos não atendidos. Se a engine não estiver disponível no ambiente, informar explicitamente a limitação e não inventar resultados de execução.

**Definition of Done:** o jogador consegue flutuar até um módulo, manobrá-lo, conectá-lo a outro e movimentar a estrutura resultante de forma fisicamente coerente, em um cenário reproduzível.
