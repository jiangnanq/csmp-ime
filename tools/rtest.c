// CSMP 测试工具：用鼠须管自带的 librime 模拟按键，打印候选。
// 用法：rtest <用户目录> <共享目录> <方案> [--opt 选项名]... <按键序列>...
#include <stdio.h>
#include <string.h>
#include "rime_api.h"

int main(int argc, char** argv) {
  if (argc < 5) {
    fprintf(stderr, "usage: %s user_dir shared_dir schema [--opt name]... keys...\n", argv[0]);
    return 1;
  }
  RimeApi* api = rime_get_api();
  RIME_STRUCT(RimeTraits, t);
  t.shared_data_dir = argv[2];
  t.user_data_dir = argv[1];
  t.prebuilt_data_dir = "/nonexistent";
  t.distribution_name = "csmp-test";
  t.distribution_code_name = "csmp-test";
  t.distribution_version = "1";
  t.app_name = "rime.csmptest";
  t.min_log_level = 1;
  api->setup(&t);
  api->initialize(&t);
  const char* opts[16]; int nopt = 0;
  for (int i = 4; i < argc; ++i) {
    if (!strcmp(argv[i], "--opt") && i + 1 < argc) { opts[nopt++] = argv[++i]; continue; }
    RimeSessionId s = api->create_session();
    api->select_schema(s, argv[3]);
    for (int k = 0; k < nopt; ++k) api->set_option(s, opts[k], True);
    api->simulate_key_sequence(s, argv[i]);
    RIME_STRUCT(RimeContext, c);
    printf("[%s] %s\n", argv[3], argv[i]);
    RIME_STRUCT(RimeCommit, cm);
    if (api->get_commit(s, &cm)) {
      printf("  commit: %s\n", cm.text);
      api->free_commit(&cm);
    }
    if (api->get_context(s, &c)) {
      printf("  preedit: %s\n", c.composition.preedit ? c.composition.preedit : "");
      for (int k = 0; k < c.menu.num_candidates; ++k)
        printf("  %d. %s%s%s\n", k + 1, c.menu.candidates[k].text,
               c.menu.candidates[k].comment ? "    // " : "",
               c.menu.candidates[k].comment ? c.menu.candidates[k].comment : "");
      api->free_context(&c);
    }
    api->destroy_session(s);
  }
  api->finalize();
  return 0;
}
