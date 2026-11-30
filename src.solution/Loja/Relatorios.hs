module Loja.Relatorios (totalVendido) where

import Loja.Tipos

totalVendido :: Loja -> Integer
totalVendido = sum . map valorTotalCentavos . pedidos
