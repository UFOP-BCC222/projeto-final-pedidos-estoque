module Loja.Pedidos (registrarPedido) where

import Loja.Consultas (buscarProduto, estoqueDisponivel)
import Loja.Tipos
import Loja.Validacao (validarCliente)

registrarPedido
  :: Solicitacao -> Loja -> Either Erro (Pedido, Loja)
registrarPedido solicitacao loja = do
  -- Mesmo uma Solicitacao construída diretamente deve ser validada.
  let codigo = codigoSolicitado solicitacao
      quantidade = quantidadeSolicitada solicitacao

  if codigo <= 0 then Left CodigoInvalido else Right ()
  if quantidade <= 0 then Left QuantidadeInvalida else Right ()
  cliente <- validarCliente (clienteSolicitante solicitacao)

  produto <- case buscarProduto codigo loja of
    Nothing -> Left (ProdutoInexistente codigo)
    Just p  -> Right p

  disponivel <- case estoqueDisponivel codigo loja of
    Nothing -> Left (ProdutoInexistente codigo)
    Just n  -> Right n

  if quantidade > disponivel
    then Left (EstoqueInsuficiente codigo quantidade disponivel)
    else do
      let proximoNumero =
            1 + maximum (0 : map numeroPedido (pedidos loja))
          pedido =
            Pedido proximoNumero codigo quantidade cliente
              (fromIntegral quantidade * precoCentavos produto)
          novaLoja = loja { pedidos = pedidos loja ++ [pedido] }
      pure (pedido, novaLoja)
