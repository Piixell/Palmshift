#include "vise.h"
#include <cassert>
#include <cstdio>
#include <string>
#include <windows.h>
static void VISE_CALL emit(void *, vise_log_level_t, vise_str_view_t msg)
{
    printf("%.*s\n", (int)msg.len, msg.data);
}
static std::wstring env()
{
    wchar_t value[4096] = {};
    GetEnvironmentVariableW(L"MM_PHONE_MEDIA", value, 4096);
    return value;
}
int wmain(int argc, wchar_t **argv)
{
    assert(argc == 2);
    std::wstring dir(argv[1]);
    auto dll = LoadLibraryW((dir + L"\\plugins\\palmshift.asi").c_str());
    assert(dll);
    auto init = (vise_plugin_entry_fn)GetProcAddress(dll, "vise_plugin_init");
    auto end = (vise_plugin_shutdown_fn)GetProcAddress(dll, "vise_plugin_shutdown");
    assert(init && end);
    vise_host_api_v1 host = {};
    host.size = sizeof(host);
    host.abi_major = 1;
    host.abi_minor = 1;
    host.log = emit;
    vise_plugin_info_v1 info = {};
    SetEnvironmentVariableW(L"MM_PHONE_MEDIA", nullptr);
    host.abi_minor = 0;
    assert(init(&host, &info) == VISE_ERR_ABI_MISMATCH);
    host.abi_minor = 1;
    assert(!init(&host, &info));
    auto file = dir + L"\\plugins\\Palmshift\\Palmshift.exe";
    assert(env() == file && info.size == sizeof(info) && info.abi_major == 1 && info.abi_minor == 1);
    assert(init(&host, &info) == VISE_ERR_ALREADY_REGISTERED);
    end(&host);
    assert(env().empty());
    SetEnvironmentVariableW(L"MM_PHONE_MEDIA", L"other");
    assert(init(&host, &info) == VISE_ERR_ALREADY_REGISTERED);
    assert(env() == L"other");
    SetEnvironmentVariableW(L"MM_PHONE_MEDIA", file.c_str());
    assert(!init(&host, &info));
    assert(env() == file);
    end(&host);
    assert(env() == file);
    FreeLibrary(dll);
    puts("PASS ABI, standalone, fallback, conflict, shutdown");
}
