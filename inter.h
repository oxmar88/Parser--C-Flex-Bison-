#ifndef INTER_H
#define INTER_H

#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>

/* Operand type */
typedef struct Operand_* pOperand;

struct Operand_ {
    enum { OP_CONSTANT, OP_VARIABLE, OP_TEMP } kind;
    union {
        int value;     // for constants (#5)
        char* name;    // for variables and temp names
    } u;
};

/* TAC types */
enum {
    IR_ASSIGN,
    IR_ADD,
    IR_SUB,
    IR_MUL,
    IR_DIV,
    IR_DEC,
    IR_RETURN,
    IR_LABEL,
    IR_GOTO,
    IR_IFGOTO,
    IR_RELOP
};

/* TAC instruction node */
typedef struct InterCode_* pInterCode;
struct InterCode_ {
    int kind;
    struct {
        pOperand result;
        pOperand op1;
        pOperand op2;
    } u;
};

/* Double-linked list */
typedef struct InterCodes_* pInterCodes;
struct InterCodes_ {
    pInterCode code;
    pInterCodes prev;
    pInterCodes next;
};

/* Whole TAC program */
typedef struct InterCodeList_* pInterCodeList;
struct InterCodeList_ {
    pInterCodes head;
    pInterCodes cur;
    int tempVarNum;
    int labelNum;
};

/* Global list used by main.c and syntax.y */
extern pInterCodeList interCodeList;

pOperand newOperand(int kind, ...);
pOperand newTemp();
pOperand newLabel(); 

pInterCodeList newInterCodeList();

void genInterCode(int kind, ...);
void printInterCode(FILE* fp, pInterCodeList list);

#endif
