%{
    #include <stdio.h>
    #include <stdlib.h>
    #include <string.h>
    #include "inter.h"

    int yylex();
    int yyerror(const char *msg) { return 0; }

    unsigned synError = 0;
%}

%code requires {
    #include "inter.h"
}

/* union */
%union {
    pOperand op;
    char*    id;
    int      intval;
}

/* TOKENS */
%token <id> ID
%token <intval> INT
%token FLOAT
%token TYPE STRUCT
%token IF ELSE WHILE RETURN
%token <id> ASSIGNOP
%token <id> RELOP
%token PLUS MINUS STAR DIV
%token AND OR NOT
%token LP RP LB RB LC RC
%token COMMA SEMI DOT

/* NONTERMS */
%type <op> VarDec Dec Exp ParamDec

/* precedence */
%right ASSIGNOP
%left OR
%left AND
%left RELOP
%left PLUS MINUS
%left STAR DIV
%right NOT
%left LP RP LB RB DOT

%%

Program:
      ExtDefList
    ;

ExtDefList:
      ExtDefList ExtDef
    | /* empty */
    ;

ExtDef:
      TYPE   ExtDecList SEMI
    | TYPE   FunDec     CompSt
    | STRUCT ID VarDec SEMI    /* FIX ADDED: handles 'struct Point p;' */
    | STRUCT SpecStruct SEMI
    ;

SpecStruct:
      ID LC DefList RC
    | LC DefList RC
    ;

ExtDecList:
      VarDec
    | ExtDecList COMMA VarDec
    ;

VarDec:
      ID { $$ = newOperand(OP_VARIABLE, $1); }
    | VarDec LB INT RB { $$ = $1; }
    ;

FunDec:
      ID LP VarList RP
    | ID LP RP
    ;

VarList:
      ParamDec
    | VarList COMMA ParamDec
    ;

ParamDec:
      TYPE   VarDec { $$ = $2; }
    | STRUCT ID VarDec { $$ = $3; }
    ;

CompSt:
      LC DefList StmtList RC
    ;

DefList:
      DefList Def
    | /* empty */
    ;

Def:
      TYPE   DecList SEMI
    | STRUCT ID DecList SEMI
    | STRUCT DecList SEMI
    ;

DecList:
      Dec
    | DecList COMMA Dec
    ;

Dec:
      VarDec {
          pOperand size = newOperand(OP_CONSTANT, 4);
          genInterCode(IR_DEC, $1, size, NULL);
          $$ = $1;
      }

    | VarDec ASSIGNOP Exp {
          pOperand size = newOperand(OP_CONSTANT, 4);
          genInterCode(IR_DEC, $1, size, NULL);
          genInterCode(IR_ASSIGN, $1, $3, NULL);
          $$ = $1;
      }
    ;

/**************** STATEMENTS ****************/

StmtList:
      StmtList Stmt
    | /* empty */
    ;

Stmt:

/* -------- IF (cond) RETURN x ELSE RETURN y -------- */
    IF LP Exp RP RETURN Exp SEMI ELSE RETURN Exp SEMI {
        pOperand Ltrue  = newLabel();
        pOperand Lfalse = newLabel();
        pOperand Lend   = newLabel();

        /* $3 already contains t1 := a < b */
        genInterCode(IR_IFGOTO, Ltrue, $3, NULL);
        genInterCode(IR_GOTO,   Lfalse, NULL);

        genInterCode(IR_LABEL, Ltrue, NULL);
        genInterCode(IR_RETURN, $6, NULL, NULL);
        genInterCode(IR_GOTO, Lend, NULL);

        genInterCode(IR_LABEL, Lfalse, NULL);
        genInterCode(IR_RETURN, $10, NULL, NULL);

        genInterCode(IR_LABEL, Lend, NULL);
    }

/* -------- IF (cond) RETURN x -------- */
  | IF LP Exp RP RETURN Exp SEMI {
        pOperand Ltrue  = newLabel();
        pOperand Lfalse = newLabel();
        pOperand Lend   = newLabel();

        genInterCode(IR_IFGOTO, Ltrue, $3, NULL);
        genInterCode(IR_GOTO,   Lfalse, NULL);

        genInterCode(IR_LABEL, Ltrue, NULL);
        genInterCode(IR_RETURN, $6, NULL, NULL);
        genInterCode(IR_GOTO, Lend, NULL);

        genInterCode(IR_LABEL, Lfalse, NULL);
        genInterCode(IR_LABEL, Lend, NULL);
    }

/* -------- IF (cond) Stmt -------- */
  | IF LP Exp RP Stmt {
        pOperand Ltrue  = newLabel();
        pOperand Lfalse = newLabel();
        pOperand Lend   = newLabel();

        genInterCode(IR_IFGOTO, Ltrue, $3, NULL);
        genInterCode(IR_GOTO,   Lfalse, NULL);

        genInterCode(IR_LABEL, Ltrue, NULL);

        /* THEN stmt already emitted */

        genInterCode(IR_GOTO, Lend, NULL);
        genInterCode(IR_LABEL, Lfalse, NULL);
        genInterCode(IR_LABEL, Lend, NULL);
    }

/* -------- WHILE (cond) Stmt -------- */
  | WHILE LP Exp RP Stmt {
        pOperand Lbegin = newLabel();
        pOperand Ltrue  = newLabel();
        pOperand Lend   = newLabel();

        genInterCode(IR_LABEL, Lbegin, NULL);

        genInterCode(IR_IFGOTO, Ltrue, $3, NULL);
        genInterCode(IR_GOTO,   Lend, NULL);

        genInterCode(IR_LABEL, Ltrue, NULL);

        genInterCode(IR_GOTO, Lbegin, NULL);
        genInterCode(IR_LABEL, Lend, NULL);
    }

  | RETURN Exp SEMI {
        genInterCode(IR_RETURN, $2, NULL, NULL);
    }

  | SEMI  
  | CompSt
  | Exp SEMI
    ;

/**************** EXPRESSIONS ****************/

Exp:
      Exp ASSIGNOP Exp {
          genInterCode(IR_ASSIGN, $1, $3, NULL);
          $$ = $1;
      }

/* arithmetic */
    | Exp PLUS Exp {
          pOperand t = newTemp();
          genInterCode(IR_ADD, t, $1, $3);
          $$ = t;
      }
    | Exp MINUS Exp {
          pOperand t = newTemp();
          genInterCode(IR_SUB, t, $1, $3);
          $$ = t;
      }
    | Exp STAR Exp {
          pOperand t = newTemp();
          genInterCode(IR_MUL, t, $1, $3);
          $$ = t;
      }
    | Exp DIV Exp {
          pOperand t = newTemp();
          genInterCode(IR_DIV, t, $1, $3);
          $$ = t;
      }

/* relational */
    | Exp RELOP Exp {
          pOperand t = newTemp();
          genInterCode(IR_RELOP, t, $1, $3, $2);
          $$ = t;
      }

/* logical */
    | Exp AND Exp {
          pOperand t = newTemp();
          genInterCode(IR_MUL, t, $1, $3);
          $$ = t;
      }
    | Exp OR Exp {
          pOperand t = newTemp();
          genInterCode(IR_ADD, t, $1, $3);
          $$ = t;
      }
    | NOT Exp {
          pOperand zero = newOperand(OP_CONSTANT, 0);
          pOperand t    = newTemp();
          genInterCode(IR_SUB, t, zero, $2);
          $$ = t;
      }
    | MINUS Exp {
          pOperand zero = newOperand(OP_CONSTANT, 0);
          pOperand t    = newTemp();
          genInterCode(IR_SUB, t, zero, $2);
          $$ = t;
      }

/* grouping */
    | LP Exp RP { $$ = $2; }
    | ID  { $$ = newOperand(OP_VARIABLE, $1); }
    | INT { $$ = newOperand(OP_CONSTANT, $1); }

/* placeholders */
    | Exp LB Exp RB { $$ = $1; }
    | Exp DOT ID { $$ = $1; }
    ;

%%
