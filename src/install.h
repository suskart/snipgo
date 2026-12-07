/* Where the installer puts things, shared by the installer and the uninstaller.
 * Per-user, no admin rights, no registry: the Start menu shortcut is the only record of
 * where snipgo was installed, and the installer reads it to find an installation. */
#pragma once
#include "lang.h"

#define INSTALL_DIR L"%LOCALAPPDATA%\\Programs\\snipgo" /* unless another folder is chosen */
#define MENU_FOLDER L"snipgo"                  /* under the user's Start menu Programs */
#define MENU_APP_LNK L"snipgo.lnk"
#define STARTUP_LNK L"snipgo.lnk"              /* under the user's Startup folder (same as the preferences) */
#define SETUP_TXN L"snipgo.setup-txn"

#ifndef INSTALL_MUTEX
#define INSTALL_MUTEX L"Local\\snipgo.install-files"
#endif
static inline HANDLE install_lock(void)
{
    HANDLE mutex = CreateMutexW(NULL, FALSE, INSTALL_MUTEX);
    if (mutex) {
        DWORD wait = WaitForSingleObject(mutex, 0);
        if (wait == WAIT_OBJECT_0 || wait == WAIT_ABANDONED)
            return mutex;
        CloseHandle(mutex);
    }
    return NULL;
}

static inline void install_unlock(HANDLE mutex)
{
    ReleaseMutex(mutex);
    CloseHandle(mutex);
}

/* Original and numbered installer backups. Other .old files belong to the user. */
static inline bool old_install_image(const WCHAR *name)
{
    WCHAR prefix[13];
    lstrcpynW(prefix, name, COUNTOF(prefix));
    if (lstrcmpiW(prefix, L"snipgo.exe") && lstrcmpiW(prefix, L"snipgo.com"))
        return false;
    const WCHAR *suffix = name + 12;
    if (*suffix++ != L'.')
        return false;
    const WCHAR *digits = suffix;
    while (*suffix >= L'0' && *suffix <= L'9')
        suffix++;
    return (suffix == digits || *suffix++ == L'.') && !lstrcmpiW(suffix, L"old");
}

/* The uninstaller's shortcut in MENU_FOLDER is named in the installer's language
 * ("Uninstall snipgo.lnk", "卸载 snipgo.lnk"). The installer writes the one of its
 * language and removes the others; the uninstaller removes them all. */
#define UNINSTALL_LNK_MAX 64
static inline void uninstall_lnk(int lang, WCHAR *out)
{
    lstrcpynW(out, lang_text(lang, S_UNINST_TITLE), UNINSTALL_LNK_MAX - 4);
    lstrcatW(out, L".lnk");
}

int uninstall_main(bool silent); /* `snipgo.exe --uninstall [/S]` */
