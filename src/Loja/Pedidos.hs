module Loja.Pedidos (registrarPedido) where

import Loja.Tipos

-- TODO 8: validar uma solicitação (inclusive se construída
-- diretamente, sem criarSolicitacao), buscar o produto,
-- verificar estoque e produzir (novoPedido, novaLoja).
--
-- Ordem dos erros: código inválido, quantidade inválida,
-- cliente inválido, produto inexistente, estoque insuficiente.
-- O número é 1 + o maior número de pedido existente (ou 1).
-- O novo pedido é acrescentado ao final da lista.
-- Esta é uma oportunidade para usar Either e notação do.
registrarPedido
  :: Solicitacao -> Loja -> Either Erro (Pedido, Loja)
registrarPedido _ _ = error "TODO: registrarPedido"
