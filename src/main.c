#include <curses.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <libpq-fe.h>

const char ENV_FILE[] = "./.env";
const char POSTGRES_CONN_PROPERTIES[][64] = {
    "host=\0", "POSTGRES_HOST\0",
    "port=\0", "POSTGRES_PORT\0",
    "dbname=\0", "POSTGRES_DB\0",
    "user=\0", "POSTGRES_USER\0",
    "password=\0", "POSTGRES_PASS\0"
};

int findFirstChar(const char* string, size_t startIndex, char c){

    size_t index = startIndex, stringLen = strlen(string);

    for(; index < stringLen; index++){
        if(c == string[index]){
            return index;
        }
    }

    if(index == stringLen){
        return index;
    }

    return -1;
}

char* substringOfLength(const char* string, size_t startIndex, size_t length){

    size_t stringLength = strlen(string);

    if(startIndex + length > stringLength)
        return NULL;

    char* substring = (char*) calloc(length + 1, sizeof(char));

    if(substring == NULL)
        return NULL;

    substring = strncpy(substring, &string[startIndex], length);

    return substring; 
}

char* substringOfIndex(const char* string, size_t startIndex, size_t stopIndex){
    size_t length = stopIndex - startIndex;
    return substringOfLength(string, startIndex, length);
}

char* getValueFromStringProperties(const char * properties, const char * key){

    if(properties == NULL || key == NULL){
        return NULL;
    }

    size_t  propertiesIndex = 0,
            propertiesLen = strlen(properties), 
            keyIndex = 0, 
            keyLen = strlen(key);

    // printf("%ld, %ld\n", propertiesLen, keyLen);
            
    int valueIndex = -1;

    while(propertiesIndex < propertiesLen){

        if(keyIndex == keyLen && properties[propertiesIndex] == '='){
            valueIndex = propertiesIndex + 1;
            break;
        }

        if(properties[propertiesIndex] == key[keyIndex]){
            // printf("%ld : %c, %ld : %c\n", propertiesIndex, properties[propertiesIndex], keyIndex, key[keyIndex]);
            keyIndex++;
            propertiesIndex++;
            continue;
        }

        keyIndex = 0;

        while(++propertiesIndex < propertiesLen && isspace(properties[propertiesIndex]) == 1);    
    }

    if(valueIndex == -1){
        return NULL;
    }

    size_t valueLength = findFirstChar(properties, valueIndex, '\n') - valueIndex;

    char* value = (char*) calloc(valueLength + 1, sizeof(char));

    value = strncpy(value, &properties[valueIndex], valueLength);

    return value;
}

const char* readEnvFile(){

    FILE* envFile = fopen(ENV_FILE, "r");

    if(!envFile){
        fprintf(stderr, "Cannot open envFile!\n");
        return NULL;
    }

    const size_t readBufferSize = 64;
    char* readBuffer = (char*) calloc(readBufferSize + 1, sizeof(char));
    
    size_t charsRead = 0, currentEnvVariablesBufferLength = 0;
    char* envVariablesBuffer = NULL;

    while((charsRead = fread(readBuffer, sizeof(char), readBufferSize, envFile))){

        currentEnvVariablesBufferLength += charsRead;

        if(envVariablesBuffer == NULL)
            envVariablesBuffer = (char*) calloc(currentEnvVariablesBufferLength + 1, sizeof(char));
        else
            envVariablesBuffer = (char*) realloc(envVariablesBuffer, currentEnvVariablesBufferLength + 1);

        readBuffer[readBufferSize] = '\0';
        envVariablesBuffer = strncat(envVariablesBuffer, readBuffer, charsRead);
        envVariablesBuffer[currentEnvVariablesBufferLength] = '\0';

        memset(readBuffer, 0, readBufferSize);
    }

    fclose(envFile);
    free(readBuffer);

    envFile = NULL;

    return envVariablesBuffer;
}

const char* pgCreateConnInfo(){

    const char *envVariables = readEnvFile();

    if(envVariables == NULL){
        fprintf(stderr, "No envs!");
        return NULL;
    }

    size_t currentConnInfoSize = 1;
    char* connInfo = (char*) calloc(currentConnInfoSize, sizeof(char));

    for(size_t i = 0; i < sizeof(POSTGRES_CONN_PROPERTIES) / sizeof(POSTGRES_CONN_PROPERTIES[0]); i += 2){
        
        const char* connInfoKey = POSTGRES_CONN_PROPERTIES[i];
        char* connInfoValue = getValueFromStringProperties(envVariables, POSTGRES_CONN_PROPERTIES[i + 1]);
    
        if(connInfoKey == NULL || connInfoValue == NULL){
            fprintf(stderr, "NULL CONN INFO PARAMETER!");
            return NULL;
        }

        currentConnInfoSize += strlen(connInfoKey);
        currentConnInfoSize += strlen(connInfoValue);
        currentConnInfoSize++; // space after conn paramter

        connInfo = (char*) realloc(connInfo, currentConnInfoSize);

        connInfo = strncat(connInfo, connInfoKey, strlen(connInfoKey));
        connInfo = strncat(connInfo, connInfoValue, strlen(connInfoValue));
        connInfo[currentConnInfoSize - 2] = ' ';
        connInfo[currentConnInfoSize - 1] = '\0';
    
        free(connInfoValue);
    }
    
    return connInfo;
}

int main()
{
    // initscr();
    // raw();
    // printw("hello world!\n");
    // refresh();
    // getch();
    // endwin();

    const char * connInfo = pgCreateConnInfo();

    PGconn* conn = PQconnectdb(connInfo);

    if(PQstatus(conn) == CONNECTION_OK){
        printf("YIPPEE\n");
    }
    else{
        fprintf(stderr, "%s", PQerrorMessage(conn));
    }

    
    PQfinish(conn);

    return 0;
}