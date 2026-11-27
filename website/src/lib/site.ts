/** Site-wide settings. */
export const site = {
	url: 'https://getkeyper.app',
	/**
	 * The public source repository, e.g. 'https://github.com/owner/keyper'. While it is null, the
	 * links that need it (source, protocol, security policy) are left out rather than broken.
	 */
	repository: 'https://github.com/atshelchin/keyper' as string | null,
	/** The developer's address: security reports (SECURITY.md) and questions about the policies. */
	email: 'hi@shelchin.com',
	/**
	 * The download page for the signed APK. Set it to `${repository}/releases/latest` once the first
	 * GitHub Release is out; while it is null, the download card says the app is coming soon.
	 */
	releases: null as string | null
};

/** A file in the repository, or null while the repository is not public. */
export function repoFile(path: string): string | null {
	return site.repository ? `${site.repository}/blob/main/${path}` : null;
}
