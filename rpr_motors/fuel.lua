-- Fraction of tank remaining. Prototype only, no automatic charges.
FuelTest={enabled=false,litresPer100km=9}
function FuelTest.afterDrive(level,litres,metres)
  if litres<=0 or metres<=0 then return level end
  return math.max(0,level-metres*FuelTest.litresPer100km/(100000*litres))
end
function FuelTest.fill(level,litres,added)
  if litres<=0 or added<=0 then return level end
  return math.min(1,level+added/litres)
end
