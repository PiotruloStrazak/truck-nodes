#include "Unity/src/unity.h"

void setUp(void) {}
void tearDown(void) {}

static void test_stub(void) {
    TEST_ASSERT_EQUAL_INT(2, 2);
}

int main()
{
    UNITY_BEGIN();
    RUN_TEST(test_stub);
    return UNITY_END();
}