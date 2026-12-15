
import std/macros

proc baseId(idDef: NimNode): NimNode =
  var id = idDef
  if id.kind == nnkPragmaExpr:
    id = id[0]
  if id.kind == nnkPostfix:  # export
    id = id[1]
  id

proc baseIdName(idDef: NimNode): string = idDef.baseId.strVal

template yieldFrom(it) =
  for i in it: yield i

proc getFields*(objTyOrRef: NimNode): NimNode =
  ## returns RecList of IdentDef/Sym
  var objTy = objTyOrRef
  if objTy.kind == nnkRefTy:
    objTy = objTy[0]
  assert objTy.kind == nnkObjectTy
  objTy[2]

proc getFieldsFromTypeDef*(tDef: NimNode): NimNode =
  tDef.expectKind nnkTypeDef
  var obj = tDef[2]
  obj.baseId.getFields

iterator fieldsFromList*(recList: NimNode): tuple[id, typ, defval: NimNode] =
  ## `recList` shall be a nnkRecList or similar
  for idDef in recList:
    let
      di = idDef.len-1
      Ti = di - 1
    let
      def = idDef[di]
      T = idDef[Ti]
    for i in 0..<Ti:
      yield (idDef[i], T, def)

iterator fieldNamesFromList*(recList: NimNode): string =
  ## `recList` shall be a nnkRecList or similar
  for idDef in recList:
    for i in 0..<idDef.len-2:
      yield idDef[i].baseIdName

iterator fieldNamesForObjTyOrRef*(objTyOrRef: NimNode): string =
  let fields = objTyOrRef.getFields
  yieldFrom fields.fieldNamesFromList

iterator fieldNamesForDef*(tDef: NimNode): string =
  ## hint: `getImpl(<type>)` returns `nnkTypeDef`
  yieldFrom fieldNamesFromList tDef.getFieldsFromTypeDef

iterator fieldNames*(T: NimNode): string =
  let tDef = T.getImpl
  yieldFrom fieldNamesForDef tDef

macro forFields2*(loopVar, loopVarForId: untyped; T: typedesc; body) =
  ## `loopVar` will be `string`
  result = newStmtList()
  let forFieldsCb = genSym(nskTemplate, "forFieldsCb")
  result.add quote do:
    template `forFieldsCb`(`loopVar`, `loopVarForId`) =
      `body`
  for field in T.fieldNames():
    result.add newCall(forFieldsCb, newLit field, ident field)
  result = newBlockStmt(result)

macro forFields*(loopVarForId: untyped; T: typedesc; body) =
  runnableExamples:
    import std/strutils
    type X = ref object
      a*: int
      b: string
    forFields fId, X:
      assert astToStr(fId) in "ab"
  result = newStmtList()
  let forFieldsCb = genSym(nskTemplate, "forFieldsCb")
  result.add quote do:
    template `forFieldsCb`(`loopVarForId`) =
      `body`
  for field in T.fieldNames():
    result.add newCall(forFieldsCb, ident field)
  result = newBlockStmt(result)

macro initFromLocals*(T: typedesc): untyped =
  runnableExamples:
    type X = ref object
      a*: int
      b: string
    var
      a = 1
      b = "asd"
    assert repr(initFromLocals(X)) == """X(a: 1, b: "asd")"""
  let tDef = T.getImpl
  result = nnkObjConstr.newTree ident tDef[0].baseIdName
  for field in tDef.fieldNamesForDef():
    let id = ident field
    result.add nnkExprColonExpr.newTree(id, id)

when isMainModule and not defined(nimdoc):
  type X = ref object
    a*{.exportc.}: int
    b: string

  forFields2(f, fId, X):
    echo f, ' ', astToStr(fId)
  var
    a = 1
    b = "asd"
  echo repr initFromLocals(X)

