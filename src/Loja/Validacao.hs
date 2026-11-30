module Loja.Validacao
  ( validarCodigo
  , validarQuantidade
  , validarCliente
  , criarSolicitacao
  ) where

import Loja.Tipos

-- TODO 4: converter o campo textual para um Int positivo.
-- Texto malformado, zero ou valor negativo: Left CodigoInvalido.
validarCodigo :: String -> Either Erro Int
validarCodigo _ = error "TODO: validarCodigo"

-- TODO 5: converter o campo textual para um Int positivo.
-- Texto malformado, zero ou valor negativo: Left QuantidadeInvalida.
validarQuantidade :: String -> Either Erro Int
validarQuantidade _ = error "TODO: validarQuantidade"

-- TODO 6: rejeitar nome vazio/apenas espaços.
-- Em sucesso, devolver o nome sem espaços nas extremidades.
validarCliente :: String -> Either Erro String
validarCliente _ = error "TODO: validarCliente"

-- TODO 7: validar os três campos independentes e construir
-- Solicitacao. Quando houver mais de um erro, prevalece o
-- primeiro na ordem: código, quantidade, cliente.
-- Esta é uma oportunidade para usar <$> e <*>.
criarSolicitacao
  :: String -> String -> String -> Either Erro Solicitacao
criarSolicitacao _ _ _ = error "TODO: criarSolicitacao"
