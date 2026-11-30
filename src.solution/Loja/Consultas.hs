module Loja.Consultas
  ( buscarProduto
  , nomeDoProduto
  , estoqueDisponivel
  ) where

import Loja.Tipos

buscarProduto :: Int -> Loja -> Maybe Produto
buscarProduto codigo loja =
  case filter ((== codigo) . codigoProduto) (produtos loja) of
    []    -> Nothing
    p : _ -> Just p

-- fmap altera apenas o resultado bem-sucedido da consulta.
nomeDoProduto :: Int -> Loja -> Maybe String
nomeDoProduto codigo loja =
  nomeProduto <$> buscarProduto codigo loja

estoqueDisponivel :: Int -> Loja -> Maybe Int
estoqueDisponivel codigo loja =
  calcular <$> buscarProduto codigo loja
  where
    calcular p =
      estoqueInicial p
        - sum [ quantidadePedido ped
              | ped <- pedidos loja
              , codigoPedido ped == codigo
              ]
