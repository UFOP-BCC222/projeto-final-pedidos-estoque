module Loja.Tipos
  ( Produto(..)
  , Solicitacao(..)
  , Pedido(..)
  , Loja(..)
  , Erro(..)
  , mensagemErro
  ) where

-- Preços e valores monetários são armazenados em centavos.
data Produto = Produto
  { codigoProduto  :: Int
  , nomeProduto    :: String
  , precoCentavos  :: Integer
  , estoqueInicial :: Int
  } deriving (Eq, Show)

-- Pedido ainda não registrado; contém dados já validados.
data Solicitacao = Solicitacao
  { codigoSolicitado     :: Int
  , quantidadeSolicitada :: Int
  , clienteSolicitante   :: String
  } deriving (Eq, Show)

data Pedido = Pedido
  { numeroPedido       :: Int
  , codigoPedido       :: Int
  , quantidadePedido   :: Int
  , clientePedido      :: String
  , valorTotalCentavos :: Integer
  } deriving (Eq, Show)

data Loja = Loja
  { produtos :: [Produto]
  , pedidos  :: [Pedido]
  } deriving (Eq, Show)

-- Falhas previstas da lógica de domínio (não da entrada/saída).
data Erro
  = CodigoInvalido
  | QuantidadeInvalida
  | ClienteInvalido
  | ProdutoInexistente Int
  | EstoqueInsuficiente Int Int Int
  deriving (Eq, Show)

mensagemErro :: Erro -> String
mensagemErro CodigoInvalido = "Código do produto inválido."
mensagemErro QuantidadeInvalida = "Quantidade inválida (deve ser positiva)."
mensagemErro ClienteInvalido = "Nome do cliente inválido."
mensagemErro (ProdutoInexistente codigo) =
  "Produto não encontrado: " ++ show codigo
mensagemErro (EstoqueInsuficiente codigo solicitado disponivel) =
  "Estoque insuficiente para o produto " ++ show codigo
    ++ " (solicitado: " ++ show solicitado
    ++ ", disponível: " ++ show disponivel ++ ")."
