%{
#define _GNU_SOURCE

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "syntax.tab.h"
#include "inter.h"

unsigned lexError = 0;
%}

%option yylineno

digit       [0-9]
letter      [A-Za-z_]
id          {letter}({letter}|{digit})*
ws          [ \t\r\n]+


%%
{ws}  {} 

"//"[^\n]*  {}

"/*"([^*]|\*+[^*/])*\*+"/"  {}

"int"       { return TYPE; }
"float"     { return TYPE; }
"struct"    { return STRUCT; }
"return"    { return RETURN; }
"if"        { return IF; }
"else"      { return ELSE; }
"while"     { return WHILE; }


{digit}+ { 
    yylval.intval = atoi(yytext);
    return INT;
}

{id} {
    yylval.id = strdup(yytext);
    return ID;
}

"="     { return ASSIGNOP; }
"=="    { return RELOP; }
"!="    { return RELOP; }
"<"     { return RELOP; }
"<="    { return RELOP; }
">"     { return RELOP; }
">="    { return RELOP; }

"+"     { return PLUS; }
"-"     { return MINUS; }
"*"     { return STAR; }
"/"     { return DIV; }

"&&"    { return AND; }
"||"    { return OR; }
"!"     { return NOT; }

";"     { return SEMI; }
","     { return COMMA; }
"."     { return DOT; }
"("     { return LP; }
")"     { return RP; }
"["     { return LB; }
"]"     { return RB; }
"{"     { return LC; }
"}"     { return RC; }


. { }


%%

int yywrap(void) {
    return 1;
}
