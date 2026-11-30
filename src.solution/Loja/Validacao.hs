module Loja.Validacao
  ( validarCodigo
  , validarQuantidade
  , validarCliente
  , criarSolicitacao
  ) where

import Data.Char (isSpace)
import Loja.Tipos
import Text.Read (readMaybe)

validarCodigo :: String -> Either Erro Int
validarCodigo texto =
  case readMaybe texto of
    Just n | n > 0 -> Right n
    _              -> Left CodigoInvalido

validarQuantidade :: String -> Either Erro Int
validarQuantidade texto =
  case readMaybe texto of
    Just n | n > 0 -> Right n
    _              -> Left QuantidadeInvalida

validarCliente :: String -> Either Erro String
validarCliente texto
  | null nome = Left ClienteInvalido
  | any (`elem` "\t\n\r") nome = Left ClienteInvalido
  | otherwise = Right nome
  where
    nome = trim texto

trim :: String -> String
trim = reverse . dropWhile isSpace . reverse . dropWhile isSpace

-- (<$>) mapeia o construtor; (<*>) combina três validações
-- independentes de campos. Either preserva o primeiro Left.
criarSolicitacao
  :: String -> String -> String -> Either Erro Solicitacao
criarSolicitacao codigo quantidade cliente =
  Solicitacao <$> validarCodigo codigo
              <*> validarQuantidade quantidade
              <*> validarCliente cliente
