module Loja.Persistencia
  ( carregarLoja
  , salvarPedidos
  , lerProdutos
  , lerPedidos
  , escreverPedidos
  , validarIntegridade
  ) where

import Control.Exception (evaluate)
import Data.Char (isSpace)
import Data.List (nub)
import Loja.Tipos
import System.Directory (removeFile, renameFile)
import System.FilePath ((</>), takeDirectory)
import System.IO (hClose, hPutStr, openTempFile)
import System.IO.Error (catchIOError)
import Text.Read (readMaybe)

-- Separação TSV simples: texto sem tabulações ou quebras internas.
-- Os arquivos possuem cabeçalhos e são codificados em UTF-8.
cabecalhoProdutos :: String
cabecalhoProdutos = "codigo\tnome\tprecoCentavos\testoqueInicial"

cabecalhoPedidos :: String
cabecalhoPedidos =
  "numeroPedido\tcodigoProduto\tquantidade\tcliente\tvalorTotalCentavos"

lerProdutos :: String -> Either String [Produto]
lerProdutos = lerTabela cabecalhoProdutos analisarProduto

lerPedidos :: String -> Either String [Pedido]
lerPedidos = lerTabela cabecalhoPedidos analisarPedido

lerTabela
  :: String -> (String -> Either String a) -> String -> Either String [a]
lerTabela cabecalho analisar conteudo =
  case map removerCR (lines conteudo) of
    h : linhas | h == cabecalho ->
      traverse analisar (filter (not . all isSpace) linhas)
    _ -> Left "Cabeçalho TSV ausente ou incorreto."

analisarProduto :: String -> Either String Produto
analisarProduto linha =
  case separar '\t' linha of
    [cod, nome, preco, estoque] ->
      case (readMaybe cod, readMaybe preco, readMaybe estoque) of
        (Just c, Just p, Just e)
          | c > 0 && p > 0 && e >= (0 :: Int)
            && not (null (trim nome)) ->
              Right (Produto c (trim nome) p e)
        _ -> Left ("Produto inválido: " ++ linha)
    _ -> Left ("Campos inválidos de produto: " ++ linha)

analisarPedido :: String -> Either String Pedido
analisarPedido linha =
  case separar '\t' linha of
    [num, cod, qtd, nome, valor] ->
      case (readMaybe num, readMaybe cod, readMaybe qtd, readMaybe valor) of
        (Just n, Just c, Just q, Just v)
          | n > (0 :: Int) && c > 0 && q > 0 && v >= (0 :: Integer)
            && not (null (trim nome)) ->
              Right (Pedido n c q (trim nome) v)
        _ -> Left ("Pedido inválido: " ++ linha)
    _ -> Left ("Campos inválidos de pedido: " ++ linha)

separar :: Char -> String -> [String]
separar separador texto =
  case break (== separador) texto of
    (campo, []) -> [campo]
    (campo, _ : resto) -> campo : separar separador resto

removerCR :: String -> String
removerCR = reverse . dropWhile (== '\r') . reverse

trim :: String -> String
trim = reverse . dropWhile isSpace . reverse . dropWhile isSpace

escreverPedidos :: [Pedido] -> String
escreverPedidos registros =
  unlines $
    cabecalhoPedidos
      : [ show (numeroPedido p)
          ++ "\t" ++ show (codigoPedido p)
          ++ "\t" ++ show (quantidadePedido p)
          ++ "\t" ++ clientePedido p
          ++ "\t" ++ show (valorTotalCentavos p)
        | p <- registros
        ]

-- Valida referências, unicidade, valores e estoque total.
-- Assim, o programa não prossegue com arquivos inconsistentes.
validarIntegridade :: Loja -> Either String Loja
validarIntegridade loja
  | not (unicos (map codigoProduto ps)) =
      Left "Códigos de produtos duplicados."
  | not (unicos (map numeroPedido rs)) =
      Left "Números de pedidos duplicados."
  | any (not . produtoValido) ps =
      Left "Produtos inconsistentes."
  | any (not . pedidoValido) rs =
      Left "Pedidos inconsistentes ou associados a produto inexistente."
  | any estoqueExcedido ps =
      Left "Pedidos excedem o estoque inicial de um produto."
  | otherwise = Right loja
  where
    ps = produtos loja
    rs = pedidos loja
    unicos xs = length xs == length (nub xs)
    produtoValido p =
      codigoProduto p > 0
        && precoCentavos p > 0
        && estoqueInicial p >= 0
        && not (null (trim (nomeProduto p)))
    pedidoValido r =
      numeroPedido r > 0
        && codigoPedido r > 0
        && quantidadePedido r > 0
        && not (null (trim (clientePedido r)))
        && '\t' `notElem` clientePedido r
        && '\n' `notElem` clientePedido r
        && case filter ((== codigoPedido r) . codigoProduto) ps of
             [p] ->
               valorTotalCentavos r
                 == fromIntegral (quantidadePedido r) * precoCentavos p
             _ -> False
    estoqueExcedido p =
      sum [toInteger (quantidadePedido r)
          | r <- rs, codigoPedido r == codigoProduto p]
        > toInteger (estoqueInicial p)

lerArquivoSeguro :: FilePath -> IO (Either String String)
lerArquivoSeguro caminho =
  catchIOError
    (do
       conteudo <- readFile caminho
       _ <- evaluate (length conteudo) -- força a leitura antes de sair do try
       pure (Right conteudo))
    (\e -> pure (Left ("Não foi possível ler " ++ caminho ++ ": " ++ show e)))

carregarLoja :: FilePath -> IO (Either String Loja)
carregarLoja pasta = do
  textoProdutos <- lerArquivoSeguro (pasta </> "produtos.tsv")
  textoPedidos  <- lerArquivoSeguro (pasta </> "pedidos.tsv")
  pure $ do
    tp <- textoProdutos
    tr <- textoPedidos
    ps <- lerProdutos tp
    rs <- lerPedidos tr
    validarIntegridade (Loja ps rs)

-- Grava em um arquivo temporário e substitui o arquivo antigo
-- somente após a escrita completa (rename atômico no mesmo volume).
salvarPedidos :: FilePath -> [Pedido] -> IO (Either String ())
salvarPedidos caminho registros =
  catchIOError
    (do
       (temporario, h) <-
         openTempFile (takeDirectory caminho) ".pedidos-tmp"
       catchIOError
         (do
            hPutStr h (escreverPedidos registros)
            hClose h
            renameFile temporario caminho
            pure (Right ()))
         (\e -> do
            catchIOError (hClose h) (\_ -> pure ())
            catchIOError (removeFile temporario) (\_ -> pure ())
            pure (Left ("Não foi possível salvar pedidos: " ++ show e))))
    (\e -> pure (Left ("Não foi possível criar arquivo temporário: " ++ show e)))
