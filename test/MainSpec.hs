module Main (main) where

import Data.Either (isLeft)
import Loja.Consultas
import Loja.Pedidos
import Loja.Persistencia
import Loja.Relatorios
import Loja.Tipos
import Loja.Validacao
import Test.Hspec

p1, p2, p3 :: Produto
p1 = Produto 101 "Lápis HB" 250 10
p2 = Produto 102 "Caderno" 1800 5
p3 = Produto 103 "Borracha" 450 0

r1, r2 :: Pedido
r1 = Pedido 4 101 3 "Ana" 750
r2 = Pedido 8 102 2 "Bia" 3600

lojaEx :: Loja
lojaEx = Loja [p1, p2, p3] [r1, r2]

solicitar :: Int -> Int -> String -> Solicitacao
solicitar = Solicitacao

main :: IO ()
main = hspec $ do

  describe "01-consultas-estoque" $ do
    it "encontra o primeiro produto pelo codigo" $
      buscarProduto 101 lojaEx `shouldBe` Just p1
    it "encontra outro produto pelo codigo" $
      buscarProduto 102 lojaEx `shouldBe` Just p2
    it "nao inventa um produto inexistente" $
      buscarProduto 999 lojaEx `shouldBe` Nothing
    it "nao encontra produto em loja vazia" $
      buscarProduto 101 (Loja [] []) `shouldBe` Nothing
    it "obtem nome a partir de um Maybe Produto" $
      nomeDoProduto 102 lojaEx `shouldBe` Just "Caderno"
    it "preserva Nothing na consulta do nome" $
      nomeDoProduto 999 lojaEx `shouldBe` Nothing
    it "desconta pedidos do estoque inicial" $
      estoqueDisponivel 101 lojaEx `shouldBe` Just 7
    it "pode ter estoque disponivel igual a zero" $
      estoqueDisponivel 103 lojaEx `shouldBe` Just 0
    it "desconta apenas pedidos do produto consultado" $
      estoqueDisponivel 102 lojaEx `shouldBe` Just 3
    it "usa Nothing quando o produto nao existe" $
      estoqueDisponivel 999 lojaEx `shouldBe` Nothing

  describe "02-validacoes-solicitacao" $ do
    it "aceita codigo positivo expresso em texto" $
      validarCodigo "101" `shouldBe` Right 101
    it "rejeita codigo nao numerico" $
      validarCodigo "abc" `shouldBe` Left CodigoInvalido
    it "rejeita codigo zero e negativo" $
      (validarCodigo "0", validarCodigo "-1")
        `shouldBe` (Left CodigoInvalido, Left CodigoInvalido)
    it "aceita quantidade positiva" $
      validarQuantidade "3" `shouldBe` Right 3
    it "rejeita quantidade zero e negativa" $
      (validarQuantidade "0", validarQuantidade "-2")
        `shouldBe` (Left QuantidadeInvalida, Left QuantidadeInvalida)
    it "rejeita quantidade nao numerica" $
      validarQuantidade "dois" `shouldBe` Left QuantidadeInvalida
    it "remove espacos das extremidades do nome" $
      validarCliente "  Ana Maria  " `shouldBe` Right "Ana Maria"
    it "rejeita cliente sem caracteres nao brancos" $
      validarCliente "  \t  " `shouldBe` Left ClienteInvalido
    it "combina tres validacoes bem-sucedidas" $
      criarSolicitacao "102" "2" "  Bia "
        `shouldBe` Right (Solicitacao 102 2 "Bia")
    it "devolve o primeiro erro entre validacoes independentes" $
      (criarSolicitacao "x" "0" " ", criarSolicitacao "102" "0" " ")
        `shouldBe` (Left CodigoInvalido, Left QuantidadeInvalida)

  describe "03-pedidos-regras" $ do
    it "registra um pedido valido com preco em centavos" $
      fmap fst (registrarPedido (solicitar 101 2 "Caio") lojaEx)
        `shouldBe` Right (Pedido 9 101 2 "Caio" 500)
    it "acrescenta um pedido sem apagar os anteriores" $
      fmap (pedidos . snd) (registrarPedido (solicitar 101 2 "Caio") lojaEx)
        `shouldBe` Right [r1, r2, Pedido 9 101 2 "Caio" 500]
    it "aceita a quantidade exatamente igual ao saldo" $
      fmap (quantidadePedido . fst)
        (registrarPedido (solicitar 101 7 "Caio") lojaEx)
        `shouldBe` Right 7
    it "rejeita quantidade maior que o disponivel" $
      registrarPedido (solicitar 101 8 "Caio") lojaEx
        `shouldBe` Left (EstoqueInsuficiente 101 8 7)
    it "rejeita codigo de produto inexistente" $
      registrarPedido (solicitar 999 1 "Caio") lojaEx
        `shouldBe` Left (ProdutoInexistente 999)
    it "rejeita um codigo nao positivo em solicitacao direta" $
      registrarPedido (solicitar 0 2 "Caio") lojaEx
        `shouldBe` Left CodigoInvalido
    it "rejeita uma quantidade igual a zero" $
      registrarPedido (solicitar 101 0 "Caio") lojaEx
        `shouldBe` Left QuantidadeInvalida
    it "rejeita quantidade negativa em solicitacao direta" $
      registrarPedido (solicitar 101 (-2) "Caio") lojaEx
        `shouldBe` Left QuantidadeInvalida
    it "rejeita cliente vazio em solicitacao direta" $
      registrarPedido (solicitar 101 1 "  ") lojaEx
        `shouldBe` Left ClienteInvalido
    it "normaliza o nome do cliente na reserva" $
      fmap (clientePedido . fst)
        (registrarPedido (solicitar 101 1 "  Caio ") lojaEx)
        `shouldBe` Right "Caio"
    it "prioriza codigo invalido sobre outros erros" $
      registrarPedido (solicitar (-1) 0 "") lojaEx
        `shouldBe` Left CodigoInvalido
    it "prioriza quantidade invalida sobre cliente invalido" $
      registrarPedido (solicitar 101 0 "") lojaEx
        `shouldBe` Left QuantidadeInvalida
    it "gera numero a partir do maior ID existente, nao da contagem" $
      fmap (numeroPedido . fst)
        (registrarPedido (solicitar 101 1 "Caio") lojaEx)
        `shouldBe` Right 9
    it "permite pedidos encadeados ate esgotar o estoque" $ do
      let primeiro = registrarPedido (solicitar 101 5 "Caio") lojaEx
          segundo = primeiro >>= \(_, novaLoja) ->
            registrarPedido (solicitar 101 3 "Lia") novaLoja
      segundo `shouldBe` Left (EstoqueInsuficiente 101 3 2)
    it "rejeita pedidos quando o estoque inicial e zero" $
      registrarPedido (solicitar 103 1 "Caio") lojaEx
        `shouldBe` Left (EstoqueInsuficiente 103 1 0)

  describe "04-relatorios-persistencia" $ do
    it "soma o total vendido em centavos" $
      totalVendido lojaEx `shouldBe` 4350
    it "totaliza zero quando nao ha pedidos" $
      totalVendido (Loja [p1] []) `shouldBe` 0
    it "interpreta TSV valido de produtos" $ do
      let tabela = "codigo\tnome\tprecoCentavos\testoqueInicial\n101\tLapis\t250\t3\n"
      lerProdutos tabela `shouldBe` Right [Produto 101 "Lapis" 250 3]
    it "faz round-trip de uma tabela de pedidos" $
      lerPedidos (escreverPedidos [r1,r2]) `shouldBe` Right [r1,r2]
    it "recusa um estado com pedidos acima do estoque" $
      validarIntegridade (Loja [p1] [Pedido 1 101 11 "Ana" 2750])
        `shouldSatisfy` isLeft

  describe "05-contextos-contratos" $ do
    it "preserva a identidade ao mapear um Maybe" $
      fmap id (buscarProduto 101 lojaEx)
        `shouldBe` buscarProduto 101 lojaEx
    it "propaga ausencia ao mapear uma consulta falha" $
      fmap nomeProduto (buscarProduto 999 lojaEx)
        `shouldBe` (Nothing :: Maybe String)
    it "permite transformar valor bem-sucedido em Either" $
      fmap (+1) (validarQuantidade "2")
        `shouldBe` Right 3
    it "preserva um erro ao aplicar fmap" $
      fmap (+1) (validarQuantidade "zero")
        `shouldBe` Left QuantidadeInvalida
    it "respeita a identidade aplicativa em Either" $
      (pure id <*> validarCodigo "3") `shouldBe` validarCodigo "3"
    it "propaga o primeiro erro da combinacao aplicativa" $
      criarSolicitacao "100" "0" ""
        `shouldBe` Left QuantidadeInvalida
    it "pode encadear validacoes dependentes em Either" $
      (validarQuantidade "2" >>= \n ->
        if n < 5 then Right (n + 1) else Left QuantidadeInvalida)
          `shouldBe` Right 3
    it "nao executa a continuacao apos Left" $
      (Left CodigoInvalido >>= \_ -> error "Continuação indevida")
        `shouldBe` (Left CodigoInvalido :: Either Erro Int)
    it "produz uma solicitacao contextualizada bem-sucedida" $
      fmap codigoSolicitado (criarSolicitacao "101" "2" "Caio")
        `shouldBe` Right 101
    it "mantem o estado de entrada imutavel em um registro" $ do
      let antes = lojaEx
          resultado = registrarPedido (solicitar 101 1 "Caio") antes
      pedidos antes `shouldBe` [r1,r2]
      fmap (length . pedidos . snd) resultado `shouldBe` Right 3
