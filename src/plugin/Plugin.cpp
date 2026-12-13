#define WIN32_LEAN_AND_MEAN
#include "vise.h"
#include <cstring>
#include <string>
#include <windows.h>
extern "C" IMAGE_DOS_HEADER __ImageBase;
static vise_str_view_t view(const char *x)
{
    return {x, strlen(x)};
}
static const wchar_t *key = L"MM_PHONE_MEDIA";
static std::wstring old, active;
static std::wstring current()
{
    wchar_t buffer[32768];
    DWORD n = GetEnvironmentVariableW(key, buffer, 32768);
    return n && n < 32768 ? std::wstring(buffer, n) : L"";
}
VISE_PLUGIN_ENTRY(const vise_host_api_v1 *host, vise_plugin_info_v1 *info)
{
    if (!host || !info)
        return VISE_ERR_INVALID_ARG;
    if (host->abi_major != VISE_ABI_MAJOR || host->abi_minor < VISE_ABI_MINOR ||
        host->size < offsetof(vise_host_api_v1, register_tick))
        return VISE_ERR_ABI_MISMATCH;
    *info = {sizeof(*info),     VISE_ABI_MAJOR,     VISE_ABI_MINOR,
             view("Palmshift"), view("1.4.0-rc.1"), view("Palmshift contributors")};
    auto log = [&](vise_log_level_t level, const char *text) {
        if (host->log)
            host->log(host->ctx, level, view(text));
    };
    try
    {
        if (!active.empty())
            return VISE_ERR_ALREADY_REGISTERED;
        wchar_t path[32768];
        DWORD n = GetModuleFileNameW(reinterpret_cast<HMODULE>(&__ImageBase), path, 32768);
        if (!n || n >= 32768)
            return VISE_ERR_NOT_FOUND;
        std::wstring dir(path, n);
        dir.resize(dir.find_last_of(L"\\/"));
        std::wstring bin = dir.substr(0, dir.find_last_of(L"\\/"));
        std::wstring exe = dir + L"\\Palmshift\\Palmshift.exe";
        for (auto &file : {exe, bin + L"\\scripts\\palmshift.luau"})
        {
            DWORD attr = GetFileAttributesW(file.c_str());
            if (attr == INVALID_FILE_ATTRIBUTES || (attr & FILE_ATTRIBUTE_DIRECTORY))
            {
                log(VISE_LOG_ERROR, "[Palmshift] Installazione incompleta");
                return VISE_ERR_NOT_FOUND;
            }
        }
        old = current();
        if (!old.empty() && _wcsicmp(old.c_str(), exe.c_str()))
        {
            log(VISE_LOG_WARN, "[Palmshift] MM_PHONE_MEDIA in uso da un'altra app");
            return VISE_ERR_ALREADY_REGISTERED;
        }
        active = exe;
        if (!SetEnvironmentVariableW(key, active.c_str()))
        {
            active.clear();
            return VISE_ERR_INTERNAL;
        }
        log(VISE_LOG_INFO, "[Palmshift] Catalogo iFruit configurato nel processo corrente");
        return VISE_OK;
    }
    catch (...)
    {
        return VISE_ERR_INTERNAL;
    }
}
VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1 *)
{
    try
    {
        if (!active.empty() && current() == active)
            SetEnvironmentVariableW(key, old.empty() ? nullptr : old.c_str());
        active.clear();
        old.clear();
    }
    catch (...)
    {
    }
}
