module Loja.Consultas
  ( buscarProduto
  , nomeDoProduto
  , estoqueDisponivel
  ) where

import Loja.Tipos

-- TODO 1: localizar um produto pelo código.
-- Retorne Nothing quando o código não existir.
buscarProduto :: Int -> Loja -> Maybe Produto
buscarProduto _ _ = error "TODO: buscarProduto"

-- TODO 2: obter o nome de um produto a partir de uma consulta
-- contextualizada. Esta é uma oportunidade de usar fmap ou <$> .
nomeDoProduto :: Int -> Loja -> Maybe String
nomeDoProduto _ _ = error "TODO: nomeDoProduto"

-- TODO 3: calcular o estoque inicial menos as quantidades
-- dos pedidos registrados para o produto. Se o produto não
-- existir, retorne Nothing.
estoqueDisponivel :: Int -> Loja -> Maybe Int
estoqueDisponivel _ _ = error "TODO: estoqueDisponivel"
