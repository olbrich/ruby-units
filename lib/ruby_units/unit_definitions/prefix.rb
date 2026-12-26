# frozen_string_literal: true

{
  "googol" => [%w[googol], 1e100],
  "quebi" => [%w[Qi Quebi quebi], 2**100],
  "robi" => [%w[Ri Robi robi], 2**90],
  "yobi" => [%w[Yi Yobi yobi], 2**80],
  "zebi" => [%w[Zi Zebi zebi], 2**70],
  "exbi" => [%w[Ei Exbi exbi], 2**60],
  "pebi" => [%w[Pi Pebi pebi], 2**50],
  "tebi" => [%w[Ti Tebi tebi], 2**40],
  "gibi" => [%w[Gi Gibi gibi], 2**30],
  "mebi" => [%w[Mi Mebi mebi], 2**20],
  "kibi" => [%w[Ki Kibi kibi], 2**10],
  "quetta" => [%w[Q Quetta quetta], 1e30],
  "ronna" => [%w[R Ronna ronna], 1e27],
  "yotta" => [%w[Y Yotta yotta], 1e24],
  "zetta" => [%w[Z Zetta zetta], 1e21],
  "exa" => [%w[E Exa exa], 1e18],
  "peta" => [%w[P Peta peta], 1e15],
  "tera" => [%w[T Tera tera], 1e12],
  "giga" => [%w[G Giga giga], 1e9],
  "mega" => [%w[M Mega mega], 1e6],
  "kilo" => [%w[k kilo], 1e3],
  "hecto" => [%w[h Hecto hecto], 1e2],
  "deca" => [%w[da Deca deca deka], 1e1],
  "1" => [%w[1], 1],
  "deci" => [%w[d Deci deci], Rational(1, 10**1)],
  "centi" => [%w[c Centi centi], Rational(1, 10**2)],
  "milli" => [%w[m Milli milli], Rational(1, 10**3)],
  "micro" => [%w[u µ Micro micro mc], Rational(1, 10**6)],
  "nano" => [%w[n Nano nano], Rational(1, 10**9)],
  "pico" => [%w[p Pico pico], Rational(1, 10**12)],
  "femto" => [%w[f Femto femto], Rational(1, 10**15)],
  "atto" => [%w[a Atto atto], Rational(1, 10**18)],
  "zepto" => [%w[z Zepto zepto], Rational(1, 10**21)],
  "yocto" => [%w[y Yocto yocto], Rational(1, 10**24)],
  "ronto" => [%w[r Ronto ronto], Rational(1, 10**27)],
  "quecto" => [%w[q Quecto quecto], Rational(1, 10**30)]
}.each do |name, definition|
  RubyUnits::Unit.define(name) do |unit|
    aliases, scalar = definition
    unit.aliases = aliases
    unit.scalar = scalar
    unit.kind = :prefix
  end
end
