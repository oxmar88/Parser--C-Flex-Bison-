#define _GNU_SOURCE

#include "inter.h"
#include <string.h>



/* global list defined here */
extern pInterCodeList interCodeList; 
extern unsigned synError;

/* creating new operand */
pOperand newOperand(int kind, ...) {
    pOperand op = (pOperand)malloc(sizeof(struct Operand_));
    op->kind = kind;

    va_list args;
    va_start(args, kind);

    if (kind == OP_CONSTANT) {
        op->u.value = va_arg(args, int);
    } else {
        char* name = va_arg(args, char*);
        op->u.name = strdup(name);
    }

    va_end(args);
    return op;
}

/* Create new temp operand */
pOperand newTemp() {
    if (interCodeList == NULL)
        interCodeList = newInterCodeList();

    char buffer[32];
    sprintf(buffer, "t%d", interCodeList->tempVarNum++);

    return newOperand(OP_TEMP, buffer);
}

/* Create new label operand */
pOperand newLabel() {
    if (interCodeList == NULL)
        interCodeList = newInterCodeList();

    char buffer[32];
    sprintf(buffer, "label%d", interCodeList->labelNum++);

    return newOperand(OP_VARIABLE, buffer);
}

/* Create new linked list */
pInterCodeList newInterCodeList() {
    pInterCodeList list = (pInterCodeList)malloc(sizeof(struct InterCodeList_));
    list->head = list->cur = NULL;
    list->tempVarNum = 1; // changed from 0 to 1
     list->labelNum = 1; // to count and name labels 
    return list;
}

/* Append TAC */
void genInterCode(int kind, ...) {
    if (interCodeList == NULL)
        interCodeList = newInterCodeList();

    pInterCode code = (pInterCode)malloc(sizeof(struct InterCode_));
    code->kind = kind;

    va_list args;
    va_start(args, kind);

    code->u.result = va_arg(args, pOperand);
    code->u.op1    = va_arg(args, pOperand);
    code->u.op2    = va_arg(args, pOperand);

    va_end(args);

    pInterCodes node = (pInterCodes)malloc(sizeof(struct InterCodes_));
    node->code = code;
    node->next = NULL;
    node->prev = interCodeList->cur;

    if (interCodeList->head == NULL)
        interCodeList->head = node;
    else
        interCodeList->cur->next = node;

    interCodeList->cur = node;
}

/* Helper: print operand */
static void printOp(FILE* fp, pOperand op) {
    if (op == NULL) return;

    switch (op->kind) {
        case OP_CONSTANT:
            fprintf(fp, "#%d", op->u.value);
            break;
        case OP_VARIABLE:
        case OP_TEMP:
            fprintf(fp, "%s", op->u.name);
            break;
    }
}

/* Print entire TAC list */
void printInterCode(FILE* fp, pInterCodeList list) {
    if (!list || !list->head) return;

    pInterCodes p = list->head;

    while (p) {
        pInterCode c = p->code;

        switch (c->kind) {

        case IR_DEC:
            fprintf(fp, "DEC ");
            printOp(fp, c->u.result);

             if (c->u.op1 == NULL) {
                    fprintf(fp, " 4\n");       
                } else {
                    fprintf(fp, " %d\n", c->u.op1->u.value);
            }
            
            //fprintf(fp, " %d\n", c->u.op1->u.value); // added line for printing dec without #
            //fprintf(fp, " ");
            //printOp(fp, c->u.op1);
            //fprintf(fp, "\n");
            break;

        case IR_ASSIGN:
            printOp(fp, c->u.result);
            fprintf(fp, " := ");
            printOp(fp, c->u.op1);
            fprintf(fp, "\n");
            break;

        case IR_ADD:
            printOp(fp, c->u.result);
            fprintf(fp, " := ");
            printOp(fp, c->u.op1);
            fprintf(fp, " + ");
            printOp(fp, c->u.op2);
            fprintf(fp, "\n");
            break;

        case IR_SUB:
            printOp(fp, c->u.result);
            fprintf(fp, " := ");
            printOp(fp, c->u.op1);
            fprintf(fp, " - ");
            printOp(fp, c->u.op2);
            fprintf(fp, "\n");
            break;

        case IR_MUL:
            printOp(fp, c->u.result);
            fprintf(fp, " := ");
            printOp(fp, c->u.op1);
            fprintf(fp, " * ");
            printOp(fp, c->u.op2);
            fprintf(fp, "\n");
            break;

        case IR_DIV:
            printOp(fp, c->u.result);
            fprintf(fp, " := ");
            printOp(fp, c->u.op1);
            fprintf(fp, " / ");
            printOp(fp, c->u.op2);
            fprintf(fp, "\n");
            break;

        case IR_RETURN:
            fprintf(fp, "RETURN ");
            printOp(fp, c->u.result);
            fprintf(fp, "\n");
            break;

        case IR_LABEL:
            fprintf(fp, "LABEL ");
            printOp(fp, c->u.result);
            fprintf(fp, " :\n");
            break;

        case IR_GOTO:
            fprintf(fp, "GOTO ");
            printOp(fp, c->u.result);
            fprintf(fp, "\n");
            break;

        case IR_IFGOTO:
            fprintf(fp, "IF ");
            printOp(fp, c->u.op1);
            fprintf(fp, " != #0 GOTO ");
            printOp(fp, c->u.result);
            fprintf(fp, "\n");
            break;

        case IR_RELOP:
            printOp(fp, c->u.result);
            fprintf(fp, " := ");
            printOp(fp, c->u.op1);
            fprintf(fp, " < ");
            printOp(fp, c->u.op2);
            fprintf(fp, "\n");
            break;
            
        }

        

        p = p->next; // go to next node 
    }
}
