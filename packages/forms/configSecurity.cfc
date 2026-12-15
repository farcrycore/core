<cfcomponent displayname="Security Configuration" extends="farcry.core.packages.forms.forms" key="security"
	hint="Security configuration settings for the web application." output="false">

	<!--- Directories and storage --->
	
	<cfproperty name="defaultUserDirectory" type="string" ftType="list" ftListData="listUserDirectories"
		ftSeq="1" ftFieldset="Directories and Storage" ftLabel="Default user directory"
		ftHint="" hint="User directory selected by default when multiple are available">

	<cfproperty name="passwordHashAlgorithm" type="string" default="bcrypt" ftType="list" ftListData="listHashAlgorithms"
		ftSeq="2" ftFieldset="Directories and Storage" ftLabel="Password hashing algorithm"
		ftHint="" hint="Algorithm used to encrypt passwords in the database">

	<!--- Errors and Debugging --->
	
	<cfproperty name="urlDebug" type="string" default="boolean" required="false"
		ftSeq="3" ftFieldset="Errors and Debugging" ftLabel="URL Debug Option"
		ftType="list" ftList="disable:Disabled,updateappkey:Allowed using Updateapp Key,boolean:Allowed using boolean"
		ftHint="Disabled turns off URL debugging, Requires Updateapp Key enables debugging with ?debug=yourupdateappkey, Allowed (default) enables debugging with ?debug=1">

	<!--- Form security --->

	<cfproperty name="bCSRFTokens" type="boolean" ftType="boolean" default="1" 
		ftSeq="5" ftFieldset="Form Security" ftLabel="Enable CSRF Tokens on forms"
		ftHint="Check this box to enable CSRF token generation/validation on all forms by default">

	<!--- User directories --->

	<cfproperty name="enabledUserDirectories" type="string" default="" required="false"
		ftSeq="6" ftFieldset="User Directories" ftLabel="Sign-in directories"
		ftType="list" ftRenderType="checkbox" ftListData="listInstalledUserDirectories"
		ftHint="Which installed user directories people may sign in with. Leave every box unticked to allow every installed directory, including any installed later. A directory that is left out cannot be used to sign in anywhere, and its password reset and registration pages are unavailable; its accounts can still be administered. The directory you are signed in through always stays ticked; to leave it out, sign in through another ticked directory first. Env: FARCRY_CONFIG_SECURITY_ENABLEDUSERDIRECTORIES, a comma separated list of the keys shown in brackets.">

	<cfproperty name="webtopUserDirectories" type="string" default="" required="false"
		ftSeq="7" ftFieldset="User Directories" ftLabel="Webtop directories"
		ftType="list" ftRenderType="checkbox" ftListData="listInstalledUserDirectories"
		ftHint="Which of the sign-in directories may hold webtop access. Leave every box unticked to allow all of them. Someone who signs in through a directory that is left out keeps their other roles, but is signed in without any role that grants webtop access. The directory you are signed in through always stays ticked; to leave it out, sign in through another ticked directory first. Env: FARCRY_CONFIG_SECURITY_WEBTOPUSERDIRECTORIES, a comma separated list of the keys shown in brackets.">

	<!--- Password policy --->
	
	<cfproperty name="passwordMinLength" type="integer" ftType="integer" default="6" ftValidation="required"
		ftSeq="10" ftFieldset="Password Policy" ftLabel="Minimum Password Length"
		ftHint="Set the minimum number of number characters required for a password. Choose 0 for no minimum length.">

	<cfproperty name="bIncludeLetters" type="boolean" ftType="boolean" default="0" 
		ftSeq="11" ftFieldset="Password Policy" ftLabel="Must include alphabetic characters"
		ftHint="">

	<cfproperty name="bIncludeMixedCase" type="boolean" ftType="boolean" default="0" 
		ftSeq="12" ftFieldset="Password Policy" ftLabel="Must include mix of UPPER and lower case letters"
		ftHint="">

	<cfproperty name="bIncludeNumeric" type="boolean" ftType="boolean" default="0" 
		ftSeq="13" ftFieldset="Password Policy" ftLabel="Must include Numeric characters"
		ftHint="">

	<cfproperty name="bIncludeSymbol" type="boolean" ftType="boolean" default="0" 
		ftSeq="14" ftFieldset="Password Policy" ftLabel="Must include Punctuation or Symbol characters"
		ftHint="">

	<cfproperty name="passwordPolicyHint" type="string" ftType="longchar" default="Minimum password length of 6 characters."
		ftSeq="30" ftFieldset="Password Policy" ftLabel="Password Policy Help Text" ftLimit="250"
		ftHint="Provide a short description of the password policy defined above.">

	<!--- Multi-factor authentication --->

	<cfproperty name="mfaEncryptKey" type="string" default="" required="false"
		ftSeq="39" ftFieldset="Multi-factor Authentication" ftLabel="Encryption key"
		ftType="string"
		ftHint="The AES key that protects stored MFA secrets. Set only via the FARCRY_CONFIG_SECURITY_MFAENCRYPTKEY environment variable; it is shown here as status only and cannot be entered or stored through the webtop.">

	<cfproperty name="mfaMode" type="string" default="off"
		ftSeq="40" ftFieldset="Multi-factor Authentication" ftLabel="MFA mode"
		ftType="list" ftList="off:Off,optional:Optional (users may enrol),required:Required for all users"
		ftHint="Governs multi-factor authentication for any user directory that supports it (the built-in username/password directory does; IdP-backed directories delegate MFA to their provider and ignore this). Off disables it entirely; Optional lets users enrol a second factor themselves; Required forces enrolment at next login. The encryption key (above) must be set before enabling.">

	<cfproperty name="mfaRequiredRoles" type="string" default=""
		ftSeq="41" ftFieldset="Multi-factor Authentication" ftLabel="Roles requiring MFA"
		ftType="list" ftListData="listMFARoles" ftSelectMultiple="true"
		ftHint="Users holding any of these roles must use MFA even when the mode is Optional. Roles are directory-agnostic, so this applies to every credential-owning user directory. Ignored when the mode is Off or Required.">

	<cfproperty name="mfaIssuer" type="string" default=""
		ftSeq="42" ftFieldset="Multi-factor Authentication" ftLabel="Issuer label"
		ftType="string"
		ftHint="The label shown in users' authenticator apps. Leave blank to use the site title, with the environment label appended outside production so staging and development entries stay distinct from production.">

	<cfproperty name="mfaPasskeys" type="boolean" ftType="boolean" default="1"
		ftSeq="43" ftFieldset="Multi-factor Authentication" ftLabel="Passkeys"
		ftHint="Whether users can set up and use passkeys. Off hides passkey set-up and passkey sign-in everywhere and refuses them server-side; a passkey a user already holds stays listed on their MFA page so they can remove it. Users whose only usable factor is a passkey then sign in with a recovery code or need an admin reset. That includes users who hold a passkey plus email under the 'only as a sole factor' email setting. Their passkeys are kept, and work again if this is turned back on. Env: FARCRY_CONFIG_SECURITY_MFAPASSKEYS, accepted values true/false, yes/no, 1/0. Blank or unset means on. Any other value turns passkeys off.">

	<cfproperty name="mfaRpId" type="string" default=""
		ftSeq="44" ftFieldset="Multi-factor Authentication" ftLabel="Passkey relying party ID"
		ftType="string"
		ftHint="The domain passkeys are bound to (an effective domain, e.g. example.gov.au). Leave blank to use the request host. Set a shared parent domain to let one passkey work across sub-domains (dev., staging., www.). A passkey enrolled under one value will not verify under another, so changing this invalidates existing passkeys.">

	<cfproperty name="mfaRpName" type="string" default=""
		ftSeq="45" ftFieldset="Multi-factor Authentication" ftLabel="Passkey display name"
		ftType="string"
		ftHint="The site name shown in the browser and operating system passkey prompt. Leave blank to use the issuer label above (the site title).">

	<cfproperty name="mfaOrigin" type="string" default=""
		ftSeq="46" ftFieldset="Multi-factor Authentication" ftLabel="Passkey allowed origin(s)"
		ftType="string"
		ftHint="The https origin(s) passkey ceremonies are accepted from, comma separated (e.g. https://www.example.gov.au). Leave blank to derive https://[request host]. Set this only when the request host is not the browser-facing address (some reverse-proxy setups).">

	<cfproperty name="mfaPasskeyUserVerification" type="string" default="preferred"
		ftSeq="47" ftFieldset="Multi-factor Authentication" ftLabel="Passkey user verification (second factor)"
		ftType="list" ftList="discouraged:Touch only (no PIN or biometric),preferred:Verify when the device offers it (default),required:Always require a PIN or biometric"
		ftHint="How hard a passkey verifies the user when it is a second factor (behind a password). 'Touch only' matches the typical security-key experience: a roaming key like a YubiKey needs only a tap, no PIN, because the password is the other factor. 'Verify when offered' uses the device PIN or biometric if it has one. 'Always require' insists on it. Platform authenticators (Windows Hello, Touch ID, Android) always verify regardless of this setting. This does NOT apply when a passkey is the primary sign-in method (passwordless): user verification is always required there.">

	<cfproperty name="mfaChallengeTimeout" type="integer" ftType="integer" default="10"
		ftSeq="48" ftFieldset="Multi-factor Authentication" ftLabel="Challenge timeout (minutes)"
		ftHint="How long a pending second factor challenge remains valid before the user must log in again.">

	<cfproperty name="mfaEncryptKeyId" type="string" default="1" required="false"
		ftSeq="49" ftFieldset="Multi-factor Authentication" ftLabel="Encryption key id"
		ftType="string"
		ftHint="Identifier stamped into newly sealed MFA secrets so the right key can be found again later. Set via FARCRY_CONFIG_SECURITY_MFAENCRYPTKEYID alongside the key, and bump it (e.g. 1 to 2) each time you rotate the encryption key. Alphanumeric; defaults to 1.">

	<cfproperty name="mfaEncryptKeysOld" type="string" default="" required="false"
		ftSeq="50" ftFieldset="Multi-factor Authentication" ftLabel="Retired encryption keys"
		ftType="string"
		ftHint="Previous encryption keys kept only so secrets sealed under them can still be decrypted during a rotation, given as id:base64key pairs (comma separated). Set only via the FARCRY_CONFIG_SECURITY_MFAENCRYPTKEYSOLD environment variable; it is shown here as a count only and cannot be entered or stored through the webtop. Remove a key here once no stored secret still uses it.">

	<cfproperty name="mfaEmailOTP" type="string" default="off"
		ftSeq="51" ftFieldset="Multi-factor Authentication" ftLabel="Email one-time-code factor"
		ftType="list" ftList="off:Off,soleFactor:On - only as a sole factor,anyFactor:On - allowed with a stronger factor"
		ftHint="Whether users may use a one-time code emailed to them as a second factor. Email is the weakest factor - its security is only as strong as the user's mailbox - so it is off by default and best reserved for users who cannot use an authenticator app or passkey. 'Only as a sole factor' offers email only to a user who has no stronger factor, keeping a strong factor strong. 'Allowed with a stronger factor' is a deliberate downgrade: an attacker who has the password and the mailbox can then bypass a stronger factor by choosing email, so enable it only where that trade-off is acceptable.">

	<cfproperty name="mfaEmailResendSeconds" type="integer" ftType="integer" default="60"
		ftSeq="52" ftFieldset="Multi-factor Authentication" ftLabel="Email code resend interval (seconds)"
		ftHint="Minimum seconds between emailed one-time codes for a single login, to throttle resends. Default 60.">

	<cfproperty name="mfaGraceUntil" type="string" default=""
		ftSeq="53" ftFieldset="Multi-factor Authentication" ftLabel="Enrolment grace period until"
		ftType="string"
		ftHint="Optional date (yyyy-mm-dd). While it is set to a future date, a user who is required to use MFA but has not yet enrolled is prompted to set it up but may skip and continue; on and after the date, enrolment is enforced. Blank enforces enrolment immediately. Applies wherever MFA is mandatory (Required mode, or a role in the list above); already-enrolled users are always challenged regardless.">

	<cfproperty name="mfaEmailMaxSendsPerHour" type="integer" ftType="integer" default="20"
		ftSeq="54" ftFieldset="Multi-factor Authentication" ftLabel="Email codes per hour (per user)"
		ftHint="Hard ceiling on emailed one-time codes a single user can be sent per hour, counted per application instance across every login attempt, so re-authenticating does not reset it (server-scope; in a multi-instance cluster the effective ceiling is this value times the number of front-end instances). This bounds guessing of the 6 digit email code by someone who already knows the password, and prevents mailbox flooding. Applies to both challenge and enrolment sends. Default 20; 0 disables the cap (not recommended while email OTP is enabled).">


	<!--- Directories and storage methods --->
	
	<cffunction name="listUserDirectories" access="public" returntype="query" description="Returns the available user directories" output="false">
		<cfset var qUD = querynew("name,value") />
		<cfset var thisud = "" />
		
		<cfset queryaddrow(qUD) />
		<cfset querysetcell(qUD,"value","") />
		<cfset querysetcell(qUD,"name","First Enabled Directory") />
		
		<!--- every ready directory is offered, including one the directory settings currently leave out, so that saving this form does not clear a default that names it --->
		<cfloop list="#application.security.userdirectoryorder#" index="thisud">
			<cfif application.security.userdirectories[thisud].isEnabled()>
				<cfset queryaddrow(qUD) />
				<cfset querysetcell(qUD,"value",thisud) />
				<cfset querysetcell(qUD,"name",application.security.userdirectories[thisud].title) />
			</cfif>
		</cfloop>
		
		<cfreturn qUD />
	</cffunction>

	<cffunction name="listInstalledUserDirectories" access="public" returntype="query" description="Returns every installed user directory, whether or not the directory settings currently permit it" output="false">
		<cfset var qUD = querynew("name,value") />
		<cfset var thisud = "" />
		<cfset var oUD = "" />
		<cfset var lSeen = "" />

		<cfloop list="#application.security.userdirectoryorder#" index="thisud">
			<cfif not listFindNoCase(lSeen, thisud)>
				<cfset lSeen = listAppend(lSeen, thisud) />
				<cfset oUD = application.security.userdirectories[thisud] />
				<cfset queryaddrow(qUD) />
				<cfset querysetcell(qUD,"value",oUD.key) />
				<cfset querysetcell(qUD,"name","#oUD.title# (#oUD.key#)" & (oUD.isEnabled() ? "" : " - not set up")) />
			</cfif>
		</cfloop>

		<cfreturn qUD />
	</cffunction>

	<cffunction name="ftValidateEnabledUserDirectories" access="public" output="false" returntype="struct" hint="Validates the sign-in directories setting">
		<cfargument name="objectid" required="true" type="string" hint="The objectid of the object that this field is part of.">
		<cfargument name="typename" required="true" type="string" hint="The name of the type that this field is part of.">
		<cfargument name="stFieldPost" required="true" type="struct" hint="The fields that are relevent to this field type.">
		<cfargument name="stMetadata" required="true" type="struct" hint="The metadata for this property.">

		<cfreturn validateDirectorySetting(value=arguments.stFieldPost.value, property="enabledUserDirectories") />
	</cffunction>

	<cffunction name="ftValidateWebtopUserDirectories" access="public" output="false" returntype="struct" hint="Validates the webtop directories setting">
		<cfargument name="objectid" required="true" type="string" hint="The objectid of the object that this field is part of.">
		<cfargument name="typename" required="true" type="string" hint="The name of the type that this field is part of.">
		<cfargument name="stFieldPost" required="true" type="struct" hint="The fields that are relevent to this field type.">
		<cfargument name="stMetadata" required="true" type="struct" hint="The metadata for this property.">

		<cfreturn validateDirectorySetting(value=arguments.stFieldPost.value, property="webtopUserDirectories") />
	</cffunction>

	<cffunction name="ftEditEnabledUserDirectories" access="public" returntype="string" output="false" hint="Renders the sign-in directories field">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />
		<cfargument name="inputClass" type="string" required="false" default="" />

		<cfreturn editDirectorySetting(typename=arguments.typename, stObject=arguments.stObject, stMetadata=arguments.stMetadata, fieldname=arguments.fieldname, inputClass=arguments.inputClass) />
	</cffunction>

	<cffunction name="ftEditWebtopUserDirectories" access="public" returntype="string" output="false" hint="Renders the webtop directories field">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />
		<cfargument name="inputClass" type="string" required="false" default="" />

		<cfreturn editDirectorySetting(typename=arguments.typename, stObject=arguments.stObject, stMetadata=arguments.stMetadata, fieldname=arguments.fieldname, inputClass=arguments.inputClass) />
	</cffunction>

	<cffunction name="editDirectorySetting" access="private" returntype="string" output="false" hint="The checkbox list for a directory setting, or a note in its place where the setting cannot be changed from here. With a note nothing is posted for the field, so the stored value stays as it is.">
		<cfargument name="typename" type="string" required="true" />
		<cfargument name="stObject" type="struct" required="true" />
		<cfargument name="stMetadata" type="struct" required="true" />
		<cfargument name="fieldname" type="string" required="true" />
		<cfargument name="inputClass" type="string" required="true" />

		<!--- a project that replaces the security component has to carry these settings before they can take effect --->
		<cfif not structKeyExists(application.security, "isUDEnabled")>
			<cfreturn '<span class="label label-important">Not available</span> <span class="help-inline">This project replaces the security component, and its copy does not support this setting. Merge the user directory changes into it first.</span>' />
		</cfif>

		<!--- not changed from an impersonated session: the directory that has to stay ticked is the administrator's own, not the impersonated user's --->
		<cfif structKeyExists(session, "impersonator")>
			<cfreturn displayDirectorySetting(structKeyExists(arguments.stMetadata, "value") ? arguments.stMetadata.value : "") & ' <span class="help-inline">This setting cannot be changed while impersonating another user.</span>' />
		</cfif>

		<cfreturn application.formtools["list"].oFactory.edit(typename=arguments.typename, stObject=arguments.stObject, stMetadata=arguments.stMetadata, fieldname=arguments.fieldname, inputClass=arguments.inputClass) />
	</cffunction>

	<cffunction name="ftDisplayEnabledUserDirectories" access="public" returntype="string" output="false" hint="Read-only display of the sign-in directories setting, e.g. when it is supplied by the environment">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />

		<cfreturn displayDirectorySetting(structKeyExists(arguments.stMetadata, "value") ? arguments.stMetadata.value : "") />
	</cffunction>

	<cffunction name="ftDisplayWebtopUserDirectories" access="public" returntype="string" output="false" hint="Read-only display of the webtop directories setting, e.g. when it is supplied by the environment">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />

		<cfreturn displayDirectorySetting(structKeyExists(arguments.stMetadata, "value") ? arguments.stMetadata.value : "") />
	</cffunction>

	<cffunction name="displayDirectorySetting" access="private" returntype="string" output="false" hint="Describes a directory setting value the way the policy reads it: keys trimmed, and a key that matches no installed directory called out">
		<cfargument name="value" type="any" required="true" />

		<cfset var aLabels = arrayNew(1) />
		<cfset var key = "" />
		<cfset var lSeen = "" />

		<cfif isSimpleValue(arguments.value)>
			<cfloop list="#arguments.value#" index="key">
				<cfset key = trim(key) />
				<cfif len(key) and not listFindNoCase(lSeen, key)>
					<cfset lSeen = listAppend(lSeen, key) />
					<cfif structKeyExists(application.security.userdirectories, key)>
						<cfset arrayAppend(aLabels, "#application.security.userdirectories[key].title# (#application.security.userdirectories[key].key#)") />
					<cfelse>
						<cfset arrayAppend(aLabels, "#key# (not installed)") />
					</cfif>
				</cfif>
			</cfloop>
		</cfif>

		<cfif not arrayLen(aLabels)>
			<cfreturn "Every installed directory" />
		</cfif>

		<cfreturn encodeForHTML(arrayToList(aLabels, ", ")) />
	</cffunction>

	<cffunction name="validateDirectorySetting" access="private" output="false" returntype="struct" hint="Reduces a posted directory setting to installed directory keys. It always passes, because this form cannot show a refused field and a refusal would discard the rest of the save: a value that cannot be accepted as posted is corrected, or the stored value is kept.">
		<cfargument name="value" type="string" required="true" hint="The posted value: a list of directory keys" />
		<cfargument name="property" type="string" required="true" hint="enabledUserDirectories or webtopUserDirectories" />

		<cfset var oField = createObject("component", application.formtools["field"].packagePath) />
		<cfset var stored = application.fapi.getConfig("security", arguments.property, "") />
		<cfset var lPosted = "" />
		<cfset var lKeys = "" />
		<cfset var key = "" />
		<cfset var currentUD = application.security.getCurrentUD() />

		<cfif not isSimpleValue(stored)>
			<cfset stored = "" />
		</cfif>

		<cfloop list="#arguments.value#" index="key">
			<cfset key = trim(key) />
			<cfif len(key) and not listFindNoCase(lPosted, key)>
				<cfset lPosted = listAppend(lPosted, key) />
				<cfif structKeyExists(application.security.userdirectories, key)>
					<cfset lKeys = listAppend(lKeys, application.security.userdirectories[key].key) />
				</cfif>
			</cfif>
		</cfloop>

		<!--- the stored value is kept: from an impersonated session, on a project whose security component does not carry the settings, and when a posted key is not an installed directory (the form offers installed ones only) --->
		<cfif structKeyExists(session, "impersonator") or not structKeyExists(application.security, "isUDEnabled") or listLen(lKeys) neq listLen(lPosted)>
			<cfreturn oField.passed(value=stored) />
		</cfif>

		<!--- the directory the current user signed in through stays ticked --->
		<cfif len(lKeys) and len(currentUD) and not listFindNoCase(lKeys, currentUD)>
			<cfset lKeys = listAppend(lKeys, structKeyExists(application.security.userdirectories, currentUD) ? application.security.userdirectories[currentUD].key : currentUD) />
		</cfif>

		<cfreturn oField.passed(value=lKeys) />
	</cffunction>

	<cffunction name="listHashAlgorithms" access="public" returntype="query" description="Returns the available password hash algorithms" output="false">
		<cfset var qPwdHash = querynew("name,value") />
		<cfset var aPwdHashes = application.security.cryptlib.getOrderedHashArray() />
		<cfset var pwdHashCount = arrayLen(aPwdHashes) />
		<cfset var i = "" />
		<cfset var oPwdHash = "" />
		
		<cfloop index="i" from="1" to="#pwdHashCount#">
			<cfset oPwdHash = aPwdHashes[i] />
			<cfset queryaddrow(qPwdHash) />
			<cfset querysetcell(qPwdHash,"value",oPwdHash.alias) />
			<cfset querysetcell(qPwdHash,"name",oPwdHash.title) />
		</cfloop>
		
		<cfreturn qPwdHash />
	</cffunction>

	<!--- Multi-factor authentication methods --->

	<!--- render the encryption key as read-only status only - never an input, never the value - so it stays env-only and out of the DB --->
	<cffunction name="ftEditMfaEncryptKey" access="public" returntype="string" output="false" hint="Render the encryption key field (edit context) as a read-only status">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />

		<cfreturn mfaEncryptKeyStatusHTML() />
	</cffunction>

	<cffunction name="ftDisplayMfaEncryptKey" access="public" returntype="string" output="false" hint="Render the encryption key field (display context, e.g. when provided read-only via the environment) as a read-only status">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />

		<cfreturn mfaEncryptKeyStatusHTML() />
	</cffunction>

	<cffunction name="mfaEncryptKeyStatusHTML" access="private" returntype="string" output="false" hint="Configured / Not set indicator for the MFA encryption key; never renders the value">
		<cfset var html = "" />
		<cfset var bConfigured = createObject("component", application.factory.oUtils.getPath("security", "mfaCrypto")).init().isKeyConfigured() />

		<cfsavecontent variable="html">
			<cfoutput>
				<cfif bConfigured>
					<span class="label label-success">Configured</span>
					<span class="help-inline">The MFA encryption key is present in the environment.</span>
				<cfelse>
					<span class="label label-important">Not set</span>
					<span class="help-inline">Set <code>FARCRY_CONFIG_SECURITY_MFAENCRYPTKEY</code> to a base64-encoded 128, 192 or 256-bit key. Multi-factor authentication cannot be enabled until this is present.</span>
				</cfif>
			</cfoutput>
		</cfsavecontent>

		<cfreturn html />
	</cffunction>

	<!--- retired keys are secret material too: render count-only status, never an input, never the values --->
	<cffunction name="ftEditMfaEncryptKeysOld" access="public" returntype="string" output="false" hint="Render the retired-keys field (edit context) as a read-only count">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />

		<cfreturn mfaEncryptKeysOldStatusHTML() />
	</cffunction>

	<cffunction name="ftDisplayMfaEncryptKeysOld" access="public" returntype="string" output="false" hint="Render the retired-keys field (display context) as a read-only count">
		<cfargument name="typename" type="string" required="false" default="" />
		<cfargument name="stObject" type="struct" required="false" default="#structNew()#" />
		<cfargument name="stMetadata" type="struct" required="false" default="#structNew()#" />
		<cfargument name="fieldname" type="string" required="false" default="" />

		<cfreturn mfaEncryptKeysOldStatusHTML() />
	</cffunction>

	<cffunction name="mfaEncryptKeysOldStatusHTML" access="private" returntype="string" output="false" hint="Count-only indicator for retired (old) MFA keys held for a rotation; never renders the values">
		<cfset var html = "" />
		<cfset var raw = application.fapi.getConfig("security", "mfaEncryptKeysOld", "") />
		<cfset var pair = "" />
		<cfset var n = 0 />
		<cfset var label = "" />

		<cfloop list="#raw#" index="pair" delimiters=",">
			<!--- count only structurally valid pairs (non-empty alphanumeric id + non-empty value), matching how getKeySet parses them --->
			<cfif find(":", pair) and len(reReplace(trim(listFirst(pair, ":")), "[^A-Za-z0-9]", "", "all")) and len(trim(listRest(pair, ":")))>
				<cfset n = n + 1 />
			</cfif>
		</cfloop>

		<cfset label = n & " retained " & (n eq 1 ? "key" : "keys") />

		<cfsavecontent variable="html">
			<cfoutput>
				<cfif n gt 0>
					<span class="label label-info">#label#</span>
					<span class="help-inline">Old keys retained so secrets sealed under them can still be decrypted. Stored secrets re-wrap to the current key as users sign in; remove a key here once none still use it.</span>
				<cfelse>
					<span class="label">None</span>
					<span class="help-inline">No retired keys. To rotate, set the new key as <code>FARCRY_CONFIG_SECURITY_MFAENCRYPTKEY</code>, bump <code>FARCRY_CONFIG_SECURITY_MFAENCRYPTKEYID</code>, and list the previous key here as <code>oldid:base64key</code> via <code>FARCRY_CONFIG_SECURITY_MFAENCRYPTKEYSOLD</code>.</span>
				</cfif>
			</cfoutput>
		</cfsavecontent>

		<cfreturn html />
	</cffunction>

	<cffunction name="listMFARoles" access="public" returntype="query" description="Returns the roles that can be required to use MFA (directory-agnostic; stored by objectid)" output="false">
		<cfset var qRoles = querynew("name,value") />
		<cfset var qFarRole = "" />

		<cfquery datasource="#application.dsn#" name="qFarRole">
			SELECT objectid, title
			FROM #application.dbowner#farRole
			ORDER BY title
		</cfquery>

		<cfloop query="qFarRole">
			<cfset queryaddrow(qRoles) />
			<cfset querysetcell(qRoles, "value", qFarRole.objectid) />
			<cfset querysetcell(qRoles, "name", qFarRole.title) />
		</cfloop>

		<cfreturn qRoles />
	</cffunction>

	<!--- Password policy methods --->
	
	<cffunction name="getPasswordPolicyRegex" returntype="string"
		hint="Returns a regular expression which can be used to test a password for meeting the required password policy">

		<cfset var regex = "^.*">

		<cfif int(application.fapi.getConfig("security","passwordMinLength")) gt 0>
			<cfset regex = regex & "(?=.{#application.fapi.getConfig("security","passwordMinLength")#})">
		</cfif>
		<cfif application.fapi.getConfig("security","bIncludeLetters")>
			<cfset regex = regex & "(?=.*[[:alpha:]])">
		</cfif>
		<cfif application.fapi.getConfig("security","bIncludeMixedCase")>
			<cfset regex = regex & "(?=.*[a-z])(?=.*[A-Z])">
		</cfif>
		<cfif application.fapi.getConfig("security","bIncludeNumeric")>
			<cfset regex = regex & "(?=.*[0-9])">
		</cfif>
		<cfif application.fapi.getConfig("security","bIncludeSymbol")>
			<cfset regex = regex & "(?=.*[^a-zA-Z-0-9])">
		</cfif>

		<cfset regex = regex & ".*$">
		
		<cfreturn regex>
	</cffunction>

</cfcomponent>