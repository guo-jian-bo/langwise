package com.langwise.login_module

import android.util.Log

object Util {

	private const val CLASS_SYSTEM_PROPERTIES = "android.os.SystemProperties"

	/**
	 * 获取get prop 字符串类型配置值(SystemProperties读取的配置)
	 *
	 * @param cfgName 配置名
	 * @param defValue 获取不到的默认值
	 * @return 成功返回实际的值，识别返回默认值
	 */
	fun getStringOfRoConfig(cfgName : String?, defValue : String) : String {
		val result = invoke(CLASS_SYSTEM_PROPERTIES, "get", arrayOf(
				String::class.java, String::class.java),
							cfgName, defValue)
		return if (result is String) {
			result
		} else defValue
	}

	/**
	 * 反射调用指定类中的指定方法
	 *
	 * @param className 方法所在的类名
	 * @param methodName 方法名
	 * @param parameterTypes 可变参数class类型数组，注意args要和其一致
	 * @param args 方法可变参数
	 * @return 方法调用返回的结果
	 */
	operator fun invoke(className : String?, methodName : String?, parameterTypes : Array<Class<*>?>, vararg args : Any?) : Any? {
		var value : Any? = null
		try {
			val clz = Class.forName(className)
			val method = clz.getDeclaredMethod(methodName, *parameterTypes)
			value = method.invoke(clz, *args)
		} catch (e : Exception) {
			Log.e("LibLogin", "unknown Exception in invoke")
		}
		return value
	}
}