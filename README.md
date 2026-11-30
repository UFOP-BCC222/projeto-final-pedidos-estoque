# Trabalho final — Sistema de pedidos e controle de estoque

**BCC111 — Programação Funcional**  
**Entrega única:** **16/12/2026** (horário exato de encerramento a confirmar pelo professor).  
**Modalidade:** individual; envio pelo repositório GitHub disponibilizado na disciplina.

## Objetivo

Concluir uma aplicação interativa em Haskell que consulta produtos, registra
pedidos e calcula o estoque disponível. O projeto integra listas, tipos
algébricos, funções puras, arquivos e os conceitos de `Functor`,
`Applicative`, `Monad` e `Either`.

O projeto já fornece menu, persistência TSV, tipos de dados e testes. A tarefa
é implementar **nove funções** nos módulos `Loja.Consultas`,
`Loja.Validacao`, `Loja.Pedidos` e `Loja.Relatorios`.

A implementação correta deve justificar naturalmente o uso das abstrações:
transformar resultados contextualizados, combinar validações independentes e
encadear verificações que dependem de resultados anteriores. Não haverá pontos
por inserir operadores desnecessários.

## Aplicação

O menu oferece:

1. listar produtos;
2. consultar produto por código;
3. consultar estoque disponível;
4. registrar pedido;
5. listar pedidos;
6. exibir resumo de vendas;
0. sair.

A loja contém produtos e pedidos já registrados. Cada pedido contém **um
único produto**. O programa usa `Integer` para representar valores em
**centavos**, sem arredondamentos de ponto flutuante.

O estoque é calculado a partir do estoque inicial de cada produto e das
quantidades de todos os pedidos registrados. Não há arquivo independente de
estoque atualizado.

\[
\operatorname{disponivel}(p) =
\operatorname{inicial}(p) -
\sum_{\substack{r \in \mathrm{pedidos}\\
                 \operatorname{codigo}(r)=\operatorname{codigo}(p)}}
\operatorname{quantidade}(r)
\]

A persistência reside nos arquivos `dados/produtos.tsv` e `dados/pedidos.tsv`.
Os arquivos possuem cabeçalhos e campos separados por **tabulação**. Não
edite os cabeçalhos. O programa valida a consistência dos registros na
inicialização; um arquivo inconsistente provoca uma mensagem de erro, não uma
aceitação silenciosa.

> **Atenção:** o menu está implementado, mas as nove funções marcadas como
> `TODO` lançam erro até serem concluídas. Portanto, a aplicação só estará
> integralmente funcional após a implementação.

## Organização dos arquivos

```text
projeto-final-pedidos-estoque/
├── app/Main.hs                   # Menu, entrada e saída
├── src/Loja/
│   ├── Tipos.hs                  # Tipos e mensagens de erro (fornecido)
│   ├── Consultas.hs              # TODO 1–3
│   ├── Validacao.hs              # TODO 4–7
│   ├── Pedidos.hs                # TODO 8
│   ├── Relatorios.hs             # TODO 9
│   └── Persistencia.hs           # TSV e validações de integridade (fornecido)
├── test/MainSpec.hs              # Testes Hspec públicos
├── dados/produtos.tsv
├── dados/pedidos.tsv
├── relatorio/RELATORIO.md
├── .github/workflows/classroom.yml
├── .github/classroom/autograding.json
├── cabal.project
└── projeto-final-pedidos-estoque.cabal
```

## Funções a implementar

**Consultas — `Loja.Consultas`:**

```haskell
buscarProduto      :: Int -> Loja -> Maybe Produto
nomeDoProduto      :: Int -> Loja -> Maybe String
estoqueDisponivel  :: Int -> Loja -> Maybe Int
```

`buscarProduto` devolve `Nothing` se o produto não existir.
`nomeDoProduto` transforma o resultado da consulta preservando o contexto
`Maybe`. `estoqueDisponivel` subtrai as quantidades pedidas para o produto;
retorna `Just 0` quando o produto existe mas não há unidades disponíveis.

**Validação — `Loja.Validacao`:**

```haskell
validarCodigo     :: String -> Either Erro Int
validarQuantidade :: String -> Either Erro Int
validarCliente    :: String -> Either Erro String

criarSolicitacao
  :: String -> String -> String -> Either Erro Solicitacao
```

Códigos e quantidades devem ser inteiros positivos; entrada textual inválida
resulta em `CodigoInvalido` ou `QuantidadeInvalida`, respectivamente.
O nome do cliente não pode ser vazio nem conter apenas espaços. A função
`validarCliente` deve remover os espaços das extremidades e rejeitar
tabulações ou quebras de linha internas, pois o campo será escrito em TSV.

`criarSolicitacao` combina três validações **independentes**. Se vários
campos forem inválidos, deve ser retornado apenas o primeiro erro, na ordem:
**código, quantidade, cliente**. Esse comportamento corresponde à instância
padrão de `Applicative` para `Either Erro`.

**Pedidos — `Loja.Pedidos`:**

```haskell
registrarPedido
  :: Solicitacao -> Loja -> Either Erro (Pedido, Loja)
```

A função é pura: não escreve arquivos. Deve conferir, nesta ordem:

1. código positivo (`CodigoInvalido`);
2. quantidade positiva (`QuantidadeInvalida`);
3. cliente válido (`ClienteInvalido`);
4. produto existente (`ProdutoInexistente codigo`);
5. quantidade até o estoque disponível
   (`EstoqueInsuficiente codigo solicitado disponivel`).

Essas verificações se aplicam **mesmo quando a `Solicitacao` foi construída
diretamente**. Em sucesso:

- normalizar o nome do cliente;
- criar pedido com número igual ao maior número já utilizado mais um (ou 1
  se não houver pedidos);
- calcular o valor total em centavos;
- **acrescentar** o pedido ao final da lista;
- retornar `Right (pedido, novaLoja)`.

Uma falha deve produzir `Left erro`, sem um novo estado. O menu só grava o
arquivo `dados/pedidos.tsv` após o sucesso da operação. A gravação é feita
primeiro em um arquivo temporário no mesmo diretório.

**Relatório — `Loja.Relatorios`:**

```haskell
totalVendido :: Loja -> Integer
```

Somar todos os `valorTotalCentavos` dos pedidos existentes. Para uma
loja sem pedidos, retornar zero.

## Exemplo de cenário

No arquivo de exemplo, o produto **101** (Lápis HB) tem estoque inicial
de 30 unidades e já possui um pedido de 2 unidades. Assim, a consulta
inicial deve indicar **28 unidades disponíveis**.

Uma solicitação de 3 unidades ao preço de 250 centavos deve originar um
pedido de **750 centavos (R$ 7,50)**, reduzir o saldo para 25 unidades e
persistir após uma nova execução do programa.

Uma solicitação de 100 unidades deverá ser recusada com
`EstoqueInsuficiente 101 100 28`, sem alterar os pedidos.

A ordem de validações e as demais situações de fronteira são verificadas
pelos testes.

## Como executar

Instale GHC e Cabal; na correção automatizada será utilizado o ambiente
configurado no workflow GitHub.

No diretório raiz do repositório, execute:

```bash
cabal update
cabal build all --enable-tests
cabal test --test-show-details=direct
cabal run projeto-final-pedidos-estoque
```

Os testes falharão enquanto houver funções `TODO`. Isso é esperado e não
significa que o projeto Cabal esteja configurado incorretamente.

Para rodar apenas um grupo de testes:

```bash
cabal run projeto-final-pedidos-estoque:test:projeto-final-pedidos-estoque-test -- \
  --no-color --match "02-validacoes-solicitacao"
```

Os grupos públicos cobrem consultas e estoque, validações, pedidos,
relatórios/persistência e contratos de valores contextualizados.
Casos adicionais poderão ser utilizados na correção.

## Avaliação — 100 pontos

| Critério | Pontos | Como será avaliado |
|---|---:|---|
| Consultas e estoque | 10 | Hspec |
| Validações e solicitações | 10 | Hspec |
| Registro e regras de negócio | 15 | Hspec |
| Relatórios e persistência | 5 | Hspec |
| Contratos contextualizados | 10 | Hspec |
| Adequação das abstrações funcionais | 10 | Inspeção das funções |
| Relatório técnico | 10 | Avaliação manual |
| Vídeo e compreensão | 30 | Avaliação manual |
| **Total** | **100** | |

A soma dos testes automatizados é **50 pontos**. Os 10 pontos manuais de
abstrações consideram a adequação conceitual de `Functor`, `Applicative`,
`Monad` e `Either`; verificar a ocorrência textual de operadores **não**
é suficiente para esse julgamento.

### Relatório técnico — 10 pontos

Preencha `relatorio/RELATORIO.md` com: organização e decisões (3), justificativa
do uso de abstrações (3), testes e limitações (2), recursos e ferramentas
utilizados (2).

Ferramentas de IA podem ser usadas como apoio. Registre com transparência
o tipo de auxílio recebido. **Não haverá penalidade por declarar seu uso.**
É sua responsabilidade compreender, verificar e explicar a solução.

### Vídeo — 30 pontos

Produza um vídeo individual de **6 a 8 minutos**, mostrando o código e
a execução do programa. O vídeo substitui uma entrevista de avaliação.
Não existe nota mínima obrigatória no vídeo.

Critérios:

- arquitetura e explicação das funções principais — 8 pontos;
- entendimento de `Functor`, `Applicative`, `Monad` e `Either` — 10 pontos;
- demonstração de sucessos, falhas e situações de fronteira — 6 pontos;
- reflexão sobre decisões de implementação e mudanças possíveis — 6 pontos.

Explique pelo menos uma função que utilize uma combinação aplicativa e outra
que empregue composição monádica, justificando suas assinaturas de tipo e
o motivo da escolha de cada técnica. Comente também como o programa poderia
ser alterado para impor um limite máximo de unidades por pedido.

A avaliação se concentra no **conteúdo técnico**, não na produção audiovisual.
Inclua no relatório um link que o professor consiga acessar.

## Orientações de entrega

- A entrega ocorre **uma única vez, até 16/12/2026**, pelo repositório GitHub
  fornecido na disciplina; não há marcos intermediários obrigatórios.
- Preserve os nomes e as assinaturas das interfaces públicas, pois o
  autograding depende delas.
- Não modifique os testes públicos para contornar falhas.
- Inclua o relatório preenchido e seu link de vídeo no repositório.
- Verifique `cabal build`, `cabal test` e o menu antes de finalizar.
- O projeto é individual. Discussões conceituais e consultas a materiais
  externos são permitidas, mas as decisões e a explicação do código entregue
  são de responsabilidade do estudante.

**Fora do escopo obrigatório:** múltiplos itens por pedido, descontos,
cancelamentos, autenticação, concorrência, interfaces gráficas e cadastro
interativo de produtos.
