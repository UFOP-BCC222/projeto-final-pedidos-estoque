module Main (main) where

import Loja.Consultas (buscarProduto, estoqueDisponivel)
import Loja.Pedidos (registrarPedido)
import Loja.Persistencia (carregarLoja, salvarPedidos)
import Loja.Relatorios (totalVendido)
import Loja.Tipos
import Loja.Validacao (criarSolicitacao)
import System.IO (hFlush, hPutStrLn, isEOF, stderr, stdout)

main :: IO ()
main = do
  putStrLn "Sistema de pedidos e controle de estoque"
  putStrLn "Dados em arquivos TSV, na pasta dados/"
  resultado <- carregarLoja "dados"
  case resultado of
    Left erro -> hPutStrLn stderr ("Erro ao carregar dados: " ++ erro)
    Right loja -> menu loja

menu :: Loja -> IO ()
menu loja = do
  putStrLn "\n===== MENU PRINCIPAL ====="
  putStrLn "1. Listar produtos"
  putStrLn "2. Consultar produto por código"
  putStrLn "3. Consultar estoque disponível"
  putStrLn "4. Registrar pedido"
  putStrLn "5. Listar pedidos"
  putStrLn "6. Exibir resumo de vendas"
  putStrLn "0. Sair"
  putStr "Escolha uma opção: "
  hFlush stdout
  fim <- isEOF
  if fim
    then putStrLn "\nEntrada encerrada."
    else do
      opcao <- getLine
      case opcao of
        "0" -> putStrLn "Até logo!"
        "1" -> do
          mapM_ exibirProduto (produtos loja)
          menu loja
        "2" -> do
          codigo <- lerInteiro "Código do produto: "
          case codigo >>= (\c -> buscarProduto c loja) of
            Nothing -> putStrLn "Produto não encontrado ou código inválido."
            Just p  -> exibirProduto p
          menu loja
        "3" -> do
          codigo <- lerInteiro "Código do produto: "
          case codigo >>= (\c -> estoqueDisponivel c loja) of
            Nothing -> putStrLn "Produto não encontrado ou código inválido."
            Just n  -> putStrLn ("Estoque disponível: " ++ show n)
          menu loja
        "4" -> do
          novaLoja <- registrarInterativo loja
          menu novaLoja
        "5" -> do
          if null (pedidos loja)
            then putStrLn "Nenhum pedido registrado."
            else mapM_ exibirPedido (pedidos loja)
          menu loja
        "6" -> do
          putStrLn ("Pedidos registrados: " ++ show (length (pedidos loja)))
          putStrLn ("Total vendido: " ++ formatarCentavos (totalVendido loja))
          menu loja
        _ -> do
          putStrLn "Opção inválida."
          menu loja

registrarInterativo :: Loja -> IO Loja
registrarInterativo loja = do
  putStr "Código do produto: "
  hFlush stdout
  codigo <- getLine
  putStr "Quantidade: "
  hFlush stdout
  quantidade <- getLine
  putStr "Nome do cliente: "
  hFlush stdout
  cliente <- getLine
  case criarSolicitacao codigo quantidade cliente of
    Left erro -> do
      putStrLn (mensagemErro erro)
      pure loja
    Right solicitacao ->
      case registrarPedido solicitacao loja of
        Left erro -> do
          putStrLn (mensagemErro erro)
          pure loja
        Right (pedido, novaLoja) -> do
          salvo <- salvarPedidos "dados/pedidos.tsv" (pedidos novaLoja)
          case salvo of
            Left erro -> do
              hPutStrLn stderr erro
              putStrLn "Pedido não registrado (falha de gravação)."
              pure loja
            Right () -> do
              putStrLn "Pedido registrado com sucesso!"
              exibirPedido pedido
              pure novaLoja

lerInteiro :: String -> IO (Maybe Int)
lerInteiro mensagem = do
  putStr mensagem
  hFlush stdout
  texto <- getLine
  case reads texto of
    [(n, "")] | n > 0 -> pure (Just n)
    _ -> pure Nothing

exibirProduto :: Produto -> IO ()
exibirProduto p =
  putStrLn $
    show (codigoProduto p) ++ " — " ++ nomeProduto p
      ++ " — " ++ formatarCentavos (precoCentavos p)
      ++ " — estoque inicial: " ++ show (estoqueInicial p)

exibirPedido :: Pedido -> IO ()
exibirPedido p =
  putStrLn $
    "Pedido " ++ show (numeroPedido p)
      ++ " | produto " ++ show (codigoPedido p)
      ++ " | quantidade " ++ show (quantidadePedido p)
      ++ " | cliente " ++ clientePedido p
      ++ " | total " ++ formatarCentavos (valorTotalCentavos p)

formatarCentavos :: Integer -> String
formatarCentavos centavos =
  let (reais, cent) = abs centavos `divMod` 100
      sinal = if centavos < 0 then "-" else ""
      centText = if cent < 10 then "0" ++ show cent else show cent
  in sinal ++ "R$ " ++ show reais ++ "," ++ centText
